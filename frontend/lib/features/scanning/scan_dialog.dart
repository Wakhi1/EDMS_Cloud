import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/api_providers.dart';
import '../../core/api/resources/settings_api.dart';
import '../../core/theme/pspf_tokens.dart';
import 'scan_bridge_client.dart';
import 'scan_page_tools.dart';
import 'scan_review.dart';

/// A finished scan: one PDF, ready to go into an upload queue.
typedef ScannedDocument = ({Uint8List bytes, String fileName});

const _kDrivers = <(String, String)>[('wia', 'WIA (most scanners)'), ('twain', 'TWAIN'), ('escl', 'eSCL / AirScan (network)')];
const _kSources = <(String, String)>[('glass', 'Flatbed (glass)'), ('feeder', 'Document feeder'), ('duplex', 'Feeder, both sides')];
const _kDpis = <int>[150, 200, 300, 400, 600];
const _kBitDepths = <(String, String)>[('color', 'Colour'), ('gray', 'Greyscale'), ('bw', 'Black & white')];
const _kPageSizes = <(String, String)>[('a4', 'A4'), ('letter', 'Letter'), ('legal', 'Legal'), ('a5', 'A5'), ('a3', 'A3')];

/// Scans from a scanner/multifunction printer attached to this PC, through
/// the NAPS2 scan bridge (local-agent/scan-bridge.js). Returns the scanned
/// PDF, or null if cancelled — the caller decides what to do with it
/// (Smart Upload adds it to its review queue).
class ScanDialog extends ConsumerStatefulWidget {
  const ScanDialog({super.key});

  static Future<ScannedDocument?> show(BuildContext context) {
    return showDialog<ScannedDocument>(context: context, barrierDismissible: false, builder: (_) => const ScanDialog());
  }

  @override
  ConsumerState<ScanDialog> createState() => _ScanDialogState();
}

enum _Phase { connecting, unreachable, noNaps2, ready, scanning, review }

class _ScanDialogState extends ConsumerState<ScanDialog> {
  _Phase _phase = _Phase.connecting;
  ScanningSettings? _settings;
  ScanBridgeClient? _client;
  String? _error;

  String _driver = 'wia';
  List<String> _devices = const [];
  bool _loadingDevices = false;
  String? _device;
  String _source = 'glass';
  int _dpi = 300;
  String _bitDepth = 'gray';
  String _pageSize = 'a4';
  bool _ocr = false;

  /// Bridge 1.1+: scan to page images, review/correct them, then build the PDF.
  bool _supportsPreview = false;
  bool _preview = true;
  List<Uint8List>? _reviewPages;
  late final _nameController = TextEditingController(text: _defaultName());

  static String _defaultName() {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return 'Scan ${now.year}-${two(now.month)}-${two(now.day)} ${two(now.hour)}${two(now.minute)}';
  }

  @override
  void initState() {
    super.initState();
    _connect();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    setState(() {
      _phase = _Phase.connecting;
      _error = null;
    });
    try {
      if (_settings == null) {
        final settings = await ref.read(settingsApiProvider).getScanning();
        _settings = settings;
        // NAPS2 OCR at scan time is the default only when NAPS2 is the chosen engine.
        _ocr = settings.ocrEngine == 'naps2';
      }
      final client = ScanBridgeClient(_settings!.scanBridgeUrl);
      final status = await client.status();
      if (!mounted) return;
      setState(() {
        _client = client;
        _supportsPreview = ScanBridgeClient.supportsPreview(status.bridgeVersion);
        _phase = status.naps2Installed ? _Phase.ready : _Phase.noNaps2;
      });
      if (status.naps2Installed) await _loadDevices();
    } on ScanBridgeException catch (e) {
      if (mounted) {
        setState(() {
          _phase = e.unreachable ? _Phase.unreachable : _Phase.noNaps2;
          _error = e.unreachable ? null : e.message;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _phase = _Phase.unreachable;
          _error = e.message;
        });
      }
    }
  }

  Future<void> _loadDevices() async {
    final client = _client;
    if (client == null) return;
    setState(() {
      _loadingDevices = true;
      _error = null;
    });
    try {
      final devices = await client.devices(_driver);
      if (!mounted) return;
      setState(() {
        _devices = devices;
        _device = devices.contains(_device) ? _device : (devices.isNotEmpty ? devices.first : null);
      });
    } on ScanBridgeException catch (e) {
      if (mounted) {
        setState(() {
          _devices = const [];
          _device = null;
          _error = e.message;
        });
      }
    } finally {
      if (mounted) setState(() => _loadingDevices = false);
    }
  }

  Future<void> _scan() async {
    final client = _client;
    final settings = _settings;
    if (client == null || settings == null || _device == null) return;
    setState(() {
      _phase = _Phase.scanning;
      _error = null;
    });
    if (_preview && _supportsPreview) {
      try {
        final pages = await client.scanImages(_request(settings));
        if (!mounted) return;
        setState(() {
          _reviewPages = pages;
          _phase = _Phase.review;
        });
      } on ScanBridgeException catch (e) {
        if (mounted) {
          setState(() {
            _phase = _Phase.ready;
            _error = e.message;
          });
        }
      }
      return;
    }
    try {
      final bytes = await client.scan((
        driver: _driver,
        device: _device,
        source: _source,
        dpi: _dpi,
        bitDepth: _bitDepth,
        pageSize: _pageSize,
        ocr: _ocr,
        ocrLanguage: settings.ocrLanguage,
      ));
      if (!mounted) return;
      Navigator.of(context).pop<ScannedDocument>((bytes: bytes, fileName: _fileName()));
    } on ScanBridgeException catch (e) {
      if (mounted) {
        setState(() {
          _phase = _Phase.ready;
          _error = e.message;
        });
      }
    }
  }

  ScanRequest _request(ScanningSettings settings) => (
    driver: _driver,
    device: _device,
    source: _source,
    dpi: _dpi,
    bitDepth: _bitDepth,
    pageSize: _pageSize,
    ocr: false,
    ocrLanguage: settings.ocrLanguage,
  );

  String _fileName() {
    var name = _nameController.text.trim().isEmpty ? _defaultName() : _nameController.text.trim();
    if (!name.toLowerCase().endsWith('.pdf')) name = '$name.pdf';
    return name;
  }

  /// "Scan more" in the review: same settings, pages appended.
  Future<List<Uint8List>?> _scanMore() async {
    final client = _client;
    final settings = _settings;
    if (client == null || settings == null) return null;
    try {
      return await client.scanImages(_request(settings));
    } on ScanBridgeException catch (e) {
      throw Exception(e.message);
    }
  }

  /// The reviewed pages -> one PDF: NAPS2 builds it (searchable when OCR is
  /// on); if the bridge can't, the app builds it and the server reads the text.
  Future<void> _finishReview(List<PageImage> pages) async {
    final client = _client!;
    final settings = _settings!;
    final stamped = [for (final p in pages) withJpegDpi(p.bytes, _dpi)];
    Uint8List pdf;
    try {
      pdf = await client.buildPdf(stamped, ocr: _ocr, ocrLanguage: settings.ocrLanguage);
    } on ScanBridgeException {
      pdf = await buildPdfLocally(pages, _dpi);
    }
    if (!mounted) return;
    Navigator.of(context).pop<ScannedDocument>((bytes: pdf, fileName: _fileName()));
  }

  @override
  Widget build(BuildContext context) {
    if (_phase == _Phase.review && _reviewPages != null) {
      final settings = _settings!;
      return Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180, maxHeight: 820),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Review and correct the scan', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),
                Expanded(
                  child: ScanReview(
                    initialPages: _reviewPages!,
                    onScanMore: _scanMore,
                    onFinish: _finishReview,
                    onBack: () => setState(() {
                      _reviewPages = null;
                      _phase = _Phase.ready;
                    }),
                    ocr: _ocr,
                    onOcrChanged: (v) => _ocr = v,
                    ocrLabel: 'Recognise the text on this PC with NAPS2 (${settings.ocrLanguage}). Off: the server reads it after upload.',
                    fileName: _nameController,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final scanning = _phase == _Phase.scanning;
    return AlertDialog(
      title: const Text('Scan a document'),
      content: SizedBox(width: 460, child: SingleChildScrollView(child: _body(context))),
      actions: [
        TextButton(onPressed: scanning ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
        if (_phase == _Phase.unreachable || _phase == _Phase.noNaps2) OutlinedButton(onPressed: _connect, child: const Text('Try again')),
        if (_phase == _Phase.ready || scanning)
          ElevatedButton.icon(
            onPressed: scanning || _device == null || _loadingDevices ? null : _scan,
            icon: scanning
                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.document_scanner_outlined, size: 16),
            label: Text(scanning ? 'Scanning…' : (_preview && _supportsPreview ? 'Scan and preview' : 'Scan')),
          ),
      ],
    );
  }

  Widget _body(BuildContext context) {
    final tokens = context.tokens;
    Widget note(String text, {Color? color}) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: (color ?? tokens.acc).withValues(alpha: 0.08),
        border: Border(left: BorderSide(color: color ?? tokens.acc, width: 3)),
      ),
      child: Text(text, style: const TextStyle(fontSize: 12, height: 1.4)),
    );

    switch (_phase) {
      case _Phase.connecting:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Row(
            children: [
              SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 12),
              Text('Looking for the scanner on this PC…'),
            ],
          ),
        );
      case _Phase.unreachable:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            note(
              'The EDMS scan bridge isn\'t running on this PC'
              '${_settings != null ? ' (nothing answered at ${_settings!.scanBridgeUrl})' : ''}.\n\n'
              'Having NAPS2 installed isn\'t enough on its own: the EDMS talks to NAPS2 through the scan bridge, '
              'a small helper program from the EDMS "local-agent" folder.\n\n'
              '1. Make sure NAPS2 is installed and your scanner works in it.\n'
              '2. Start the scan bridge: run-scan-bridge.ps1 in the local-agent folder (its README shows how to '
              'start it automatically when you sign in to Windows). Ask your administrator if you don\'t have it.\n'
              '3. Click Try again.',
              color: tokens.warn,
            ),
            if (_error != null) ...[const SizedBox(height: 8), Text(_error!, style: TextStyle(fontSize: 11.5, color: tokens.bad))],
          ],
        );
      case _Phase.noNaps2:
        return note(_error ?? 'The scan bridge is running, but NAPS2 is not installed on this PC. Install it from naps2.com, then click Try again.', color: tokens.warn);
      case _Phase.ready:
      case _Phase.scanning:
      case _Phase.review:
        return _form(context, note);
    }
  }

  Widget _form(BuildContext context, Widget Function(String, {Color? color}) note) {
    final tokens = context.tokens;
    final settings = _settings!;
    final enabled = _phase == _Phase.ready;

    DropdownButtonFormField<T> select<T>(String label, T value, List<(T, String)> options, ValueChanged<T> onChanged) {
      return DropdownButtonFormField<T>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [for (final (v, text) in options) DropdownMenuItem<T>(value: v, child: Text(text, overflow: TextOverflow.ellipsis))],
        onChanged: enabled ? (v) => v == null ? null : onChanged(v) : null,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              flex: 2,
              child: select('Driver', _driver, _kDrivers, (v) {
                setState(() => _driver = v);
                _loadDevices();
              }),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: _loadingDevices
                  ? const InputDecorator(
                      decoration: InputDecoration(labelText: 'Scanner'),
                      child: LinearProgressIndicator(),
                    )
                  : DropdownButtonFormField<String>(
                      key: ValueKey('$_driver/${_devices.length}'),
                      initialValue: _device,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Scanner',
                        suffixIcon: IconButton(
                          tooltip: 'Look for scanners again',
                          icon: const Icon(Icons.refresh, size: 16),
                          onPressed: enabled ? _loadDevices : null,
                        ),
                      ),
                      hint: const Text('No scanner found'),
                      items: [for (final d in _devices) DropdownMenuItem(value: d, child: Text(d, overflow: TextOverflow.ellipsis))],
                      onChanged: enabled ? (v) => setState(() => _device = v) : null,
                    ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: select('Paper source', _source, _kSources, (v) => setState(() => _source = v))),
            const SizedBox(width: 8),
            Expanded(child: select('Page size', _pageSize, _kPageSizes, (v) => setState(() => _pageSize = v))),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: select('Colour', _bitDepth, _kBitDepths, (v) => setState(() => _bitDepth = v))),
            const SizedBox(width: 8),
            Expanded(child: select('Resolution', _dpi, [for (final d in _kDpis) (d, '$d dpi')], (v) => setState(() => _dpi = v))),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _nameController,
          enabled: enabled,
          decoration: const InputDecoration(labelText: 'File name', suffixText: '.pdf'),
        ),
        const SizedBox(height: 4),
        SwitchListTile(
          value: _preview && _supportsPreview,
          onChanged: enabled && _supportsPreview ? (v) => setState(() => _preview = v) : null,
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: const Text('Preview and correct pages before adding', style: TextStyle(fontSize: 12.5)),
          subtitle: Text(
            _supportsPreview
                ? 'Rotate, crop, straighten, clean up, reorder or delete pages — and scan more — before the PDF is made.'
                : 'Needs scan bridge 1.1 or later on this PC — update the local-agent folder to turn this on.',
            style: TextStyle(fontSize: 11, color: tokens.ink3),
          ),
        ),
        SwitchListTile(
          value: _ocr,
          onChanged: enabled ? (v) => setState(() => _ocr = v) : null,
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text('Make searchable with NAPS2 OCR (${settings.ocrLanguage})', style: const TextStyle(fontSize: 12.5)),
          subtitle: Text(
            _ocr
                ? 'Text is recognised on this PC while scanning.'
                : settings.ocrEngine == 'naps2'
                ? 'Off: the server reads the text after upload instead.'
                : 'The server\'s built-in OCR reads the text after upload (the default OCR engine).',
            style: TextStyle(fontSize: 11, color: tokens.ink3),
          ),
        ),
        if (_phase == _Phase.scanning) ...[
          const SizedBox(height: 4),
          note(_source == 'glass' ? 'Scanning — keep the lid closed until it finishes.' : 'Scanning every page in the feeder…'),
        ],
        if (_error != null) ...[const SizedBox(height: 8), Text(_error!, style: TextStyle(fontSize: 11.5, color: tokens.bad))],
      ],
    );
  }
}
