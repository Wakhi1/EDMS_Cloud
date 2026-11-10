import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/api/api_providers.dart';
import '../../../../core/api/resources/settings_api.dart';
import '../../../../core/auth/auth_providers.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/auth/deployment_access_provider.dart';
import '../../../../core/theme/pspf_tokens.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../scanning/scan_bridge_client.dart';
import '../../providers/settings_providers.dart';

/// Settings → OCR & scanning: which OCR engine reads text out of scans and
/// images (`ocr_engine`, see backend/services/ocr.service.js), in which
/// language(s), and where the NAPS2 scan bridge listens on scanning PCs.
/// Everyone can see it (the Scan dialog uses the same values); only a
/// System Administrator can change it, matching PUT /api/settings/:key.
class OcrScanningSettingsTab extends ConsumerStatefulWidget {
  const OcrScanningSettingsTab({super.key});

  @override
  ConsumerState<OcrScanningSettingsTab> createState() => _OcrScanningSettingsTabState();
}

class _OcrScanningSettingsTabState extends ConsumerState<OcrScanningSettingsTab> {
  String? _engine;
  final _languageController = TextEditingController();
  final _bridgeController = TextEditingController();
  bool _seeded = false;
  bool _saving = false;
  bool _testing = false;
  ({bool ok, String message})? _bridgeResult;

  @override
  void dispose() {
    _languageController.dispose();
    _bridgeController.dispose();
    super.dispose();
  }

  void _seed(ScanningSettings s) {
    if (_seeded) return;
    _seeded = true;
    _engine = s.ocrEngine;
    _languageController.text = s.ocrLanguage;
    _bridgeController.text = s.scanBridgeUrl;
  }

  Future<void> _save(ScanningSettings current) async {
    final api = ref.read(settingsApiProvider);
    final language = _languageController.text.trim().toLowerCase();
    final bridge = _bridgeController.text.trim();
    setState(() => _saving = true);
    try {
      if (_engine != null && _engine != current.ocrEngine) await api.update('ocr_engine', _engine!);
      if (language != current.ocrLanguage) await api.update('ocr_language', language);
      if (bridge != current.scanBridgeUrl) await api.update('scan_bridge_url', bridge);
      ref.invalidate(scanningSettingsProvider);
      ref.invalidate(systemSettingsListProvider);
      _seeded = false;
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('OCR & scanning settings saved.')));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _testBridge() async {
    setState(() {
      _testing = true;
      _bridgeResult = null;
    });
    try {
      final status = await ScanBridgeClient(_bridgeController.text.trim()).status();
      _bridgeResult = status.naps2Installed
          ? (ok: true, message: 'Scan bridge ${status.bridgeVersion ?? ''} is running on this PC and NAPS2 is installed.')
          : (ok: false, message: 'The scan bridge is running on this PC, but NAPS2 is not installed.');
    } on ScanBridgeException catch (e) {
      _bridgeResult = (ok: false, message: e.message);
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final authState = ref.watch(authControllerProvider).valueOrNull;
    // OCR/scanning settings are deployment-wide: only the running organisation's admins change them.
    final isAdmin = authState is LoginAuthenticated && authState.user.role == 'System Administrator' && ref.watch(canManageDeploymentProvider);
    final settingsAsync = ref.watch(scanningSettingsProvider);

    return settingsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => ErrorState(message: error is ApiException ? error.message : '$error', onRetry: () => ref.invalidate(scanningSettingsProvider)),
      data: (current) {
        _seed(current);
        Widget engineOption(String value, String title, String detail) => RadioListTile<String>(
          value: value,
          groupValue: _engine,
          onChanged: isAdmin ? (v) => setState(() => _engine = v) : null,
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          subtitle: Text(detail, style: TextStyle(fontSize: 11.5, color: tokens.ink2, height: 1.35)),
        );

        return ListView(
          children: [
            Text('Default OCR engine', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 2),
            Text(
              'Reads the text out of scans, photos and image-only PDFs so they can be searched.',
              style: TextStyle(fontSize: 11.5, color: tokens.ink3),
            ),
            const SizedBox(height: 4),
            engineOption(
              'builtin',
              'Built-in (Tesseract, on the server)',
              'Works with no setup. The server reads the text of every uploaded scan, image or image-only PDF.',
            ),
            engineOption(
              'naps2',
              'NAPS2',
              'Scans made in the app with the Scan button are made searchable by NAPS2 on the scanning PC while scanning. '
                  'Other files needing OCR use NAPS2 on the server if it is installed there, otherwise the built-in engine.',
            ),
            if (_engine == 'naps2')
              Padding(
                padding: const EdgeInsets.only(left: 4, top: 2, bottom: 4),
                child: Text(
                  current.serverNaps2Installed
                      ? 'NAPS2 is installed on the server — it is used for server-side OCR too.'
                      : 'NAPS2 is not installed on the server — server-side OCR falls back to the built-in engine.',
                  style: TextStyle(fontSize: 11.5, color: current.serverNaps2Installed ? tokens.ok : tokens.ink2),
                ),
              ),
            const SizedBox(height: 10),
            TextField(
              controller: _languageController,
              enabled: isAdmin,
              decoration: const InputDecoration(
                labelText: 'OCR language(s)',
                helperText: 'Three-letter codes, joined with + for several — e.g. eng, or eng+por. '
                    'For NAPS2, install each on the scanning PCs: NAPS2.Console.exe --install ocr-eng',
                helperMaxLines: 3,
              ),
            ),
            const Divider(height: 32),
            Text('Scanning from inside the EDMS', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 2),
            Text(
              'Smart Upload\'s Scan button scans from a scanner or printer attached to the user\'s own PC, through NAPS2 and the '
              'EDMS scan bridge running on that PC (the local-agent folder — see its README).',
              style: TextStyle(fontSize: 11.5, color: tokens.ink3),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _bridgeController,
                    enabled: isAdmin,
                    decoration: const InputDecoration(
                      labelText: 'Scan bridge address',
                      helperText: 'Where the bridge listens on each scanning PC — normally http://127.0.0.1:7820',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: OutlinedButton(
                    onPressed: _testing ? null : _testBridge,
                    child: _testing
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Test on this PC'),
                  ),
                ),
              ],
            ),
            if (_bridgeResult != null)
              Container(
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                color: (_bridgeResult!.ok ? tokens.ok : tokens.bad).withValues(alpha: 0.08),
                child: Text(_bridgeResult!.message, style: const TextStyle(fontSize: 12)),
              ),
            const SizedBox(height: 18),
            if (isAdmin)
              Align(
                alignment: Alignment.centerLeft,
                child: ElevatedButton(
                  onPressed: _saving ? null : () => _save(current),
                  child: _saving ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save changes'),
                ),
              )
            else
              Text(
                'These settings apply to the whole deployment — only a System Administrator of the organisation that runs it can change them.',
                style: TextStyle(fontSize: 11.5, color: tokens.ink3),
              ),
          ],
        );
      },
    );
  }
}
