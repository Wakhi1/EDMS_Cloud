import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/access/access.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/auth/deployment_access_provider.dart';
import '../../../core/models/capture_batch_row.dart';
import '../../../core/models/capture_batch_summary.dart';
import '../../../core/models/department_row.dart';
import '../../../core/models/document_type_row.dart';
import '../../../core/models/folder_row.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/pspf_tokens.dart';
import '../../../core/theme/ui_config.dart';
import '../../../core/utils/file_saver/file_saver.dart';
import '../../../core/utils/format_bytes.dart';
import '../../../core/utils/mime_type.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/status_chip.dart';
import '../../departments/providers/departments_providers.dart';
import '../../repository/providers/repository_providers.dart';
import '../../scanning/scan_dialog.dart';
import '../providers/capture_providers.dart';
import 'record_capture_batch_dialog.dart';
import 'widgets/batch_detail_dialog.dart';
import 'widgets/new_batch_dialog.dart';

/// An intake channel: where captured files come from.
class _Channel {
  const _Channel(this.key, this.label, this.icon, this.description, {this.connector = false});

  /// A capture_batches.source, or 'uploads' for manual + device uploads.
  final String key;
  final String label;
  final IconData icon;
  final String description;

  /// An automated connector configured in Integrations (watched folder, FTP, email).
  final bool connector;
}

const _channels = <_Channel>[
  _Channel('watched_folder', 'Watched folder', PhosphorIconsDuotone.folderOpen,
      'Files dropped into the intake folder on the server (or sent there by a scanner, an FTP account or a local agent).', connector: true),
  _Channel('ftp', 'FTP intake', PhosphorIconsDuotone.uploadSimple, 'Files collected from a folder on an FTP server.', connector: true),
  _Channel('email_intake', 'Email intake', PhosphorIconsDuotone.envelopeSimple, 'Attachments of unread messages in a mailbox ("scan to email").',
      connector: true),
  _Channel('network_scanner', 'Scanner', PhosphorIconsDuotone.scan, 'Scanned in the app from a scanner or printer on your PC (NAPS2).'),
  _Channel('uploads', 'Uploads', PhosphorIconsDuotone.trayArrowUp, 'Files uploaded in batches from this screen.'),
];

final _selectedChannelProvider = StateProvider.autoDispose<String>((ref) => 'watched_folder');

class CaptureScreen extends ConsumerStatefulWidget {
  const CaptureScreen({super.key});

  @override
  ConsumerState<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends ConsumerState<CaptureScreen> {
  bool _exporting = false;

  void _refresh() {
    ref.invalidate(captureBatchesSummaryProvider);
    ref.invalidate(captureBatchListProvider);
    ref.invalidate(captureConnectorStatusProvider);
    ref.invalidate(capturedFilesProvider);
    ref.invalidate(watchedFolderFilesProvider);
  }

  void _snack(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<({List<FolderRow> folders, List<DocumentTypeRow> types, List<DepartmentRow> departments})?> _filingOptions() async {
    try {
      final folders = await ref.read(foldersProvider.future);
      final types = await ref.read(documentTypesProvider.future);
      if (folders.isEmpty) {
        _snack('No repository folders exist yet — create one in Repository first.');
        return null;
      }
      // Roles without People access just get "All departments".
      final departments = await ref.read(departmentsListProvider.future).catchError((_) => <DepartmentRow>[]);
      return (folders: folders, types: types, departments: departments.where((d) => d.isActive).toList());
    } on ApiException catch (e) {
      _snack(e.message);
      return null;
    }
  }

  Future<void> _upload(List<({List<int> bytes, String fileName, String mimeType})> files, {required String source, required int folderId, int? documentTypeId, int? departmentId}) async {
    try {
      final outcome = await ref.read(captureBatchesApiProvider).upload(files: files, source: source, folderId: folderId, documentTypeId: documentTypeId, departmentId: departmentId);
      _refresh();
      _snack('Batch ${outcome.batchNo}: ${outcome.succeeded} of ${outcome.total} captured');
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _newBatch() async {
    final options = await _filingOptions();
    if (options == null || !mounted) return;
    final result = await NewBatchDialog.show(context, folders: options.folders, documentTypes: options.types, departments: options.departments);
    if (result == null) return;
    ref.read(_selectedChannelProvider.notifier).state = 'uploads';
    await _upload(result.files, source: result.source, folderId: result.folderId, documentTypeId: result.documentTypeId, departmentId: result.departmentId);
  }

  /// Scan from this PC's scanner (NAPS2 scan bridge), choose where to file it, capture it.
  Future<void> _scan() async {
    final scanned = await ScanDialog.show(context);
    if (scanned == null || !mounted) return;
    final options = await _filingOptions();
    if (options == null || !mounted) return;
    final filing = await _FileScanDialog.show(context, fileName: scanned.fileName, folders: options.folders, types: options.types, departments: options.departments);
    if (filing == null) return;
    ref.read(_selectedChannelProvider.notifier).state = 'network_scanner';
    await _upload(
      [(bytes: scanned.bytes, fileName: scanned.fileName, mimeType: 'application/pdf')],
      source: 'network_scanner',
      folderId: filing.folderId,
      documentTypeId: filing.documentTypeId,
      departmentId: filing.departmentId,
    );
  }

  Future<void> _recordBatch() async {
    final result = await showDialog<({String batchNo, String source, int pages, int documents, double successRate})>(
      context: context,
      builder: (_) => const RecordCaptureBatchDialog(),
    );
    if (result == null) return;
    try {
      await ref
          .read(captureBatchesApiProvider)
          .recordBatch(batchNo: result.batchNo, source: result.source, pages: result.pages, documents: result.documents, successRate: result.successRate);
      _refresh();
      _snack('Batch recorded.');
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _exportCsv() async {
    setState(() => _exporting = true);
    try {
      final result = await ref.read(captureBatchesApiProvider).exportCsv();
      final saved = await saveBytes(bytes: result.bytes, fileName: result.fileName, mimeType: 'text/csv');
      if (saved) _snack('Saved ${result.fileName}');
    } on ApiException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final summary = ref.watch(captureBatchesSummaryProvider).valueOrNull ?? const <CaptureBatchSummary>[];
    final connectors = ref.watch(captureConnectorStatusProvider).valueOrNull ?? const <CaptureConnectorStatus>[];
    final selected = ref.watch(_selectedChannelProvider);
    final channel = _channels.firstWhere((c) => c.key == selected);
    final narrow = MediaQuery.sizeOf(context).width < 700;

    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(onPressed: _scan, icon: const Icon(PhosphorIconsRegular.scan, size: 16), label: const Text('Scan')),
        ElevatedButton.icon(onPressed: _newBatch, icon: const Icon(PhosphorIconsRegular.uploadSimple, size: 16), label: const Text('Upload files')),
        PopupMenuButton<String>(
          tooltip: 'More',
          icon: Icon(PhosphorIconsBold.dotsThreeVertical, size: 18, color: tokens.ink2),
          onSelected: (v) {
            if (v == 'export') _exportCsv();
            if (v == 'log') _recordBatch();
            if (v == 'refresh') _refresh();
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'refresh', child: Text('Refresh')),
            PopupMenuItem(value: 'export', enabled: !_exporting, child: const Text('Export batches (CSV)')),
            const PopupMenuItem(value: 'log', child: Text('Log a batch captured elsewhere')),
          ],
        ),
      ],
    );

    return RefreshIndicator(
      onRefresh: () async => _refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: narrow ? 12 : context.ui.d('pagePaddingH'), vertical: context.ui.d('pagePaddingV')),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flex(
              direction: narrow ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: narrow ? CrossAxisAlignment.start : CrossAxisAlignment.center,
              children: [
                Flexible(
                  fit: narrow ? FlexFit.loose : FlexFit.tight,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Capture & Scan', style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 2),
                      Text('Scan, upload and automated intake — every file and where it went', style: TextStyle(fontSize: 12, color: tokens.ink2)),
                    ],
                  ),
                ),
                if (narrow) const SizedBox(height: 10),
                actions,
              ],
            ),
            const SizedBox(height: 16),
            _KpiStrip(rows: summary),
            const SizedBox(height: 16),
            _ChannelGrid(summary: summary, connectors: connectors, selected: selected),
            const SizedBox(height: 16),
            _ChannelPanel(
              key: ValueKey(channel.key),
              channel: channel,
              connector: connectors.where((c) => c.id == channel.key).firstOrNull,
              onScan: _scan,
              onUpload: _newBatch,
              onChanged: _refresh,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// KPI strip and channel cards
// ---------------------------------------------------------------------------

class _KpiStrip extends StatelessWidget {
  const _KpiStrip({required this.rows});

  final List<CaptureBatchSummary> rows;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final batches = rows.fold<int>(0, (s, r) => s + r.batches);
    final pages = rows.fold<int>(0, (s, r) => s + r.totalPages);
    final documents = rows.fold<int>(0, (s, r) => s + r.totalDocuments);
    final success = rows.isEmpty ? null : rows.fold<double>(0, (s, r) => s + r.avgSuccessRate) / rows.length;
    final tiles = [
      ('Documents captured', '$documents', PhosphorIconsRegular.files),
      ('Pages', '$pages', PhosphorIconsRegular.bookOpenText),
      ('Batches', '$batches', PhosphorIconsRegular.stack),
      ('Average success', success == null ? '—' : '${success.toStringAsFixed(1)}%', PhosphorIconsRegular.checkCircle),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final perRow = constraints.maxWidth >= 760 ? 4 : 2;
        final width = (constraints.maxWidth - 10 * (perRow - 1)) / perRow;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (label, value, icon) in tiles)
              Container(
                width: width,
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
                decoration: BoxDecoration(
                  color: tokens.surf,
                  border: Border(
                    top: BorderSide(color: tokens.acc, width: 2),
                    left: BorderSide(color: tokens.line),
                    right: BorderSide(color: tokens.line),
                    bottom: BorderSide(color: tokens.line),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(icon, size: 18, color: tokens.accD),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 9.5, letterSpacing: 0.6, fontWeight: FontWeight.w700, color: tokens.ink2),
                          ),
                          Text(value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ChannelGrid extends ConsumerWidget {
  const _ChannelGrid({required this.summary, required this.connectors, required this.selected});

  final List<CaptureBatchSummary> summary;
  final List<CaptureConnectorStatus> connectors;
  final String selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    int captured(String key) => summary
        .where((r) => key == 'uploads' ? (r.source == 'manual_upload' || r.source == 'device_upload') : r.source == key)
        .fold<int>(0, (s, r) => s + r.totalDocuments);

    return LayoutBuilder(
      builder: (context, constraints) {
        final perRow = constraints.maxWidth >= 1100 ? 5 : (constraints.maxWidth >= 700 ? 3 : (constraints.maxWidth >= 440 ? 2 : 1));
        final width = (constraints.maxWidth - 10 * (perRow - 1)) / perRow;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final c in _channels)
              SizedBox(
                width: width,
                child: _ChannelCard(
                  channel: c,
                  connector: connectors.where((s) => s.id == c.key).firstOrNull,
                  captured: captured(c.key),
                  selected: c.key == selected,
                  onTap: () => ref.read(_selectedChannelProvider.notifier).state = c.key,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ChannelCard extends StatelessWidget {
  const _ChannelCard({required this.channel, required this.connector, required this.captured, required this.selected, required this.onTap});

  final _Channel channel;
  final CaptureConnectorStatus? connector;
  final int captured;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final c = connector;
    final (String state, Color color) = !channel.connector
        ? ('In app', tokens.info)
        : c == null
        ? ('Not set up', tokens.ink3)
        : !c.enabled
        ? ('Off', tokens.ink3)
        : !c.destinationSet
        ? ('No destination', tokens.warn)
        : c.status == 'error'
        ? ('Error', tokens.bad)
        : ('Active', tokens.ok);

    return Material(
      color: selected ? tokens.sel : tokens.surf,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 112,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            border: Border.all(color: selected ? tokens.acc : tokens.line, width: selected ? 1.5 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(channel.icon, size: 20, color: tokens.accD),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(channel.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    color: color.withValues(alpha: 0.12),
                    child: Text(
                      state.toUpperCase(),
                      style: TextStyle(fontSize: 8.5, letterSpacing: 0.5, fontWeight: FontWeight.w800, color: color),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text('$captured', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1)),
              Text('documents captured', style: TextStyle(fontSize: 10.5, color: tokens.ink3)),
              const SizedBox(height: 2),
              Text(
                c == null
                    ? channel.description
                    : c.lastSyncAt != null
                    ? 'Checked ${_ago(DateTime.tryParse(c.lastSyncAt!))}${c.pollEvery != null ? ' · every ${c.pollEvery}' : ''}'
                    : 'Never checked yet',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10.5, color: tokens.ink2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _ago(DateTime? t) {
  if (t == null) return '';
  final d = DateTime.now().difference(t.toLocal());
  if (d.inMinutes < 1) return 'just now';
  if (d.inHours < 1) return '${d.inMinutes} min ago';
  if (d.inDays < 1) return '${d.inHours} h ago';
  return '${d.inDays} d ago';
}

String _date(DateTime? t) {
  if (t == null) return '—';
  final l = t.toLocal();
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  String two(int n) => n.toString().padLeft(2, '0');
  return '${l.day} ${months[l.month - 1]} ${l.year}, ${two(l.hour)}:${two(l.minute)}';
}

// ---------------------------------------------------------------------------
// Channel panel: captured files, server folder, batches
// ---------------------------------------------------------------------------

class _ChannelPanel extends ConsumerStatefulWidget {
  const _ChannelPanel({super.key, required this.channel, required this.connector, required this.onScan, required this.onUpload, required this.onChanged});

  final _Channel channel;
  final CaptureConnectorStatus? connector;
  final VoidCallback onScan;
  final VoidCallback onUpload;
  final VoidCallback onChanged;

  @override
  ConsumerState<_ChannelPanel> createState() => _ChannelPanelState();
}

class _ChannelPanelState extends ConsumerState<_ChannelPanel> {
  int _tab = 0;
  bool _running = false;

  bool get _hasServerFolder => widget.channel.key == 'watched_folder';

  Future<void> _runNow() async {
    setState(() => _running = true);
    try {
      final message = await ref.read(captureBatchesApiProvider).runConnector(widget.channel.key);
      widget.onChanged();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${widget.channel.label}: $message')));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final home = ref.watch(isHomeCompanyProvider);
    final c = widget.connector;
    final tabs = [
      ('Captured files', PhosphorIconsRegular.files),
      if (_hasServerFolder && home) ('Server folder', PhosphorIconsRegular.hardDrives),
      ('Batches', PhosphorIconsRegular.stack),
    ];
    final tab = _tab.clamp(0, tabs.length - 1);
    final label = tabs[tab].$1;

    return Container(clipBehavior: context.ui.cardClip, 
      decoration: BoxDecoration(borderRadius: context.ui.cardRadius, 
        color: tokens.surf,
        border: context.ui.cardBorder(tokens.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 4),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 8,
              spacing: 12,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(widget.channel.icon, size: 22, color: tokens.accD),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.channel.label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                            Text(widget.channel.description, style: TextStyle(fontSize: 11.5, color: tokens.ink2)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (widget.channel.key == 'network_scanner')
                      ElevatedButton.icon(onPressed: widget.onScan, icon: const Icon(PhosphorIconsRegular.scan, size: 15), label: const Text('Scan')),
                    if (widget.channel.key == 'uploads')
                      ElevatedButton.icon(onPressed: widget.onUpload, icon: const Icon(PhosphorIconsRegular.uploadSimple, size: 15), label: const Text('Upload files')),
                    if (widget.channel.connector && home) ...[
                      OutlinedButton.icon(
                        onPressed: _running ? null : _runNow,
                        icon: _running
                            ? const SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(PhosphorIconsRegular.arrowsClockwise, size: 15),
                        label: const Text('Check now'),
                      ),
                      TextButton.icon(
                        onPressed: () => context.go('/integrations'),
                        icon: const Icon(PhosphorIconsRegular.gearSix, size: 15),
                        label: const Text('Settings'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (widget.channel.connector && c != null && (!c.enabled || !c.destinationSet || c.status == 'error'))
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: tokens.warn.withValues(alpha: 0.08),
                border: Border(left: BorderSide(color: tokens.warn, width: 3)),
              ),
              child: Text(
                !c.enabled
                    ? '${widget.channel.label} is switched off, so nothing is collected automatically. Turn it on in Integrations.'
                    : !c.destinationSet
                    ? 'No destination folder is chosen, so files wait and nothing is captured. Choose one in Integrations.'
                    : 'The last check failed — open Settings and use Test connection to see why.',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: tokens.line)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < tabs.length; i++)
                    InkWell(
                      onTap: () => setState(() => _tab = i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: i == tab ? tokens.acc : Colors.transparent, width: 2)),
                        ),
                        child: Row(
                          children: [
                            Icon(tabs[i].$2, size: 14, color: i == tab ? tokens.accD : tokens.ink2),
                            const SizedBox(width: 6),
                            Text(tabs[i].$1, style: TextStyle(fontSize: 12.5, fontWeight: i == tab ? FontWeight.w600 : FontWeight.w400)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: switch (label) {
              'Server folder' => _ServerFolderView(onChanged: widget.onChanged),
              'Batches' => _BatchesView(source: widget.channel.key),
              _ => _CapturedFilesView(source: widget.channel.key, onChanged: widget.onChanged),
            },
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Captured files
// ---------------------------------------------------------------------------

class _CapturedFilesView extends ConsumerStatefulWidget {
  const _CapturedFilesView({required this.source, required this.onChanged});

  final String source;
  final VoidCallback onChanged;

  @override
  ConsumerState<_CapturedFilesView> createState() => _CapturedFilesViewState();
}

class _CapturedFilesViewState extends ConsumerState<_CapturedFilesView> {
  String? _status;
  String _q = '';
  final _selected = <int>{};
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _snack(String m) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _download(CapturedFile f) async {
    try {
      final content = await ref.read(documentsApiProvider).content(f.documentId!);
      final saved = await saveBytes(bytes: content.bytes, fileName: content.fileName ?? f.fileName, mimeType: content.contentType);
      if (saved) _snack('Saved ${content.fileName ?? f.fileName}');
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _archive(CapturedFile f) async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Move ${f.recordNo ?? f.fileName} to the recycle bin?',
      body: 'The record is archived, not erased — it can be restored from the Repository\'s recycle bin.',
      okLabel: 'Move to recycle bin',
      danger: true,
    );
    if (ok == null) return;
    try {
      await ref.read(documentsApiProvider).delete(f.documentId!);
      ref.invalidate(capturedFilesProvider);
      widget.onChanged();
      _snack('${f.recordNo ?? f.fileName} moved to the recycle bin');
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  /// Removes capture entries (admins: Capture "delete"). Optionally also
  /// sends the records they filed to the recycle bin — never for
  /// duplicates, which point at the original record.
  Future<void> _deleteEntries(List<CapturedFile> files) async {
    if (files.isEmpty) return;
    final filed = files.where((f) => f.status == 'succeeded' && f.documentId != null && f.documentStatus != 'archived' && f.documentStatus != 'disposed').length;
    final withRecord = await showDialog<bool>(
      context: context,
      builder: (_) => _DeleteEntriesDialog(count: files.length, label: files.length == 1 ? files.first.fileName : null, filedRecords: filed),
    );
    if (withRecord == null) return;
    try {
      final r = await ref.read(captureBatchesApiProvider).deleteItems([for (final f in files) f.id], withRecord: withRecord);
      setState(_selected.clear);
      ref.invalidate(capturedFilesProvider);
      widget.onChanged();
      _snack([
        '${r.deleted} entr${r.deleted == 1 ? 'y' : 'ies'} deleted',
        if (r.archived > 0) '${r.archived} record${r.archived == 1 ? '' : 's'} moved to the recycle bin',
        if (r.skipped.isNotEmpty) '${r.skipped.length} skipped — no delete access to ${r.skipped.join(', ')}',
      ].join(' · '));
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _retry(CapturedFile f) async {
    try {
      await ref.read(captureBatchesApiProvider).requeueWatchedFolderFile('failed', f.fileName);
      ref.invalidate(watchedFolderFilesProvider);
      _snack('${f.fileName} queued — it will be captured on the next check');
    } on ApiException catch (e) {
      _snack(e.statusCode == 404 ? '${f.fileName} is no longer in the failed folder' : e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final async = ref.watch(capturedFilesProvider((source: widget.source, status: _status, q: _q)));
    final home = ref.watch(isHomeCompanyProvider);
    final narrow = MediaQuery.sizeOf(context).width < 820;
    final canDelete = ref.watch(accessProvider).can('capture', 'delete');
    final loaded = async.valueOrNull ?? const <CapturedFile>[];
    _selected.retainAll({for (final f in loaded) f.id});

    final filters = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 260,
          height: 36,
          child: TextField(
            controller: _search,
            style: const TextStyle(fontSize: 12.5),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Search file name, record number, title',
              prefixIcon: const Icon(PhosphorIconsRegular.magnifyingGlass, size: 15),
              prefixIconConstraints: const BoxConstraints(minWidth: 32),
              suffixIcon: _q.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, size: 14),
                      onPressed: () {
                        _search.clear();
                        setState(() {
                          _q = '';
                          _selected.clear();
                        });
                      },
                    ),
            ),
            onSubmitted: (v) => setState(() {
              _q = v.trim();
              _selected.clear();
            }),
          ),
        ),
        for (final (value, text) in const [(null, 'All'), ('succeeded', 'Captured'), ('failed', 'Failed'), ('duplicate', 'Duplicates')])
          ChoiceChip(
            label: Text(text, style: const TextStyle(fontSize: 12)),
            selected: _status == value,
            onSelected: (_) => setState(() {
              _status = value;
              _selected.clear();
            }),
            visualDensity: VisualDensity.compact,
          ),
        if (canDelete && _selected.isNotEmpty) ...[
          const SizedBox(width: 4),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: tokens.bad, visualDensity: VisualDensity.compact),
            icon: const Icon(PhosphorIconsRegular.trash, size: 15),
            label: Text('Delete ${_selected.length} selected'),
            onPressed: () => _deleteEntries([for (final f in loaded) if (_selected.contains(f.id)) f]),
          ),
          TextButton(onPressed: () => setState(_selected.clear), child: const Text('Clear selection')),
        ],
      ],
    );

    Widget check(CapturedFile f) => SizedBox(
      width: 36,
      child: Checkbox(
        value: _selected.contains(f.id),
        visualDensity: VisualDensity.compact,
        onChanged: (v) => setState(() => v == true ? _selected.add(f.id) : _selected.remove(f.id)),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        filters,
        const SizedBox(height: 10),
        async.when(
          loading: () => const Padding(padding: EdgeInsets.all(28), child: Center(child: CircularProgressIndicator())),
          error: (e, _) => Text(e is ApiException ? e.message : '$e', style: TextStyle(color: tokens.bad)),
          data: (files) {
            if (files.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 30),
                child: Column(
                  children: [
                    Icon(PhosphorIconsDuotone.tray, size: 30, color: tokens.ink3),
                    const SizedBox(height: 8),
                    Text(
                      _q.isNotEmpty || _status != null ? 'No files match.' : 'Nothing has been captured through this channel yet.',
                      style: TextStyle(color: tokens.ink2),
                    ),
                  ],
                ),
              );
            }
            Widget menu(CapturedFile f) => PopupMenuButton<String>(
              tooltip: 'Actions',
              icon: Icon(PhosphorIconsBold.dotsThreeVertical, size: 16, color: tokens.ink2),
              onSelected: (v) {
                if (v == 'open') context.go(RoutePaths.viewerFor('${f.documentId}'));
                if (v == 'download') _download(f);
                if (v == 'archive') _archive(f);
                if (v == 'retry') _retry(f);
                if (v == 'delete') _deleteEntries([f]);
                if (v == 'batch') showDialog(context: context, builder: (_) => BatchDetailDialog(batchId: f.batchId));
              },
              itemBuilder: (_) => [
                if (f.documentId != null) ...[
                  const PopupMenuItem(value: 'open', child: Text('Open record')),
                  const PopupMenuItem(value: 'download', child: Text('Download file')),
                ],
                const PopupMenuItem(value: 'batch', child: Text('View batch')),
                if (f.status == 'failed' && widget.source == 'watched_folder' && home) const PopupMenuItem(value: 'retry', child: Text('Retry capture')),
                if (f.documentId != null && f.status == 'succeeded' && f.documentStatus != 'archived' && f.documentStatus != 'disposed')
                  const PopupMenuItem(value: 'archive', child: Text('Move record to recycle bin')),
                if (canDelete) ...[
                  const PopupMenuDivider(),
                  PopupMenuItem(value: 'delete', child: Text('Delete entry…', style: TextStyle(color: tokens.bad))),
                ],
              ],
            );

            StatusChip statusChip(CapturedFile f) => StatusChip(
              f.status == 'succeeded' ? 'captured' : f.status,
              tone: f.status == 'succeeded' ? StatusTone.ok : (f.status == 'duplicate' ? StatusTone.warn : StatusTone.bad),
            );

            if (narrow) {
              return Column(
                children: [
                  for (final f in files)
                    InkWell(
                      onTap: f.documentId == null ? null : () => context.go(RoutePaths.viewerFor('${f.documentId}')),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: tokens.line)),
                        ),
                        child: Row(
                          children: [
                            if (canDelete) check(f),
                            Icon(_fileIcon(f.fileName), size: 20, color: tokens.accD),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(f.fileName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                                  Text(
                                    f.errorMessage ?? '${f.recordNo ?? ''} · ${_date(f.capturedAt)}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 11, color: f.errorMessage != null ? tokens.bad : tokens.ink3),
                                  ),
                                ],
                              ),
                            ),
                            statusChip(f),
                            menu(f),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            }

            TextStyle head = TextStyle(fontSize: 10.5, letterSpacing: 0.5, fontWeight: FontWeight.w700, color: tokens.ink2);
            return Container(clipBehavior: context.ui.cardClip, 
              decoration: BoxDecoration(borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line)),
              child: Column(
                children: [
                  Container(
                    color: tokens.surf2,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        if (canDelete)
                          SizedBox(
                            width: 36,
                            child: Checkbox(
                              tristate: true,
                              visualDensity: VisualDensity.compact,
                              value: _selected.isEmpty ? false : (_selected.length == files.length ? true : null),
                              onChanged: (_) => setState(() => _selected.length == files.length ? _selected.clear() : _selected.addAll(files.map((f) => f.id))),
                            ),
                          ),
                        Expanded(flex: 5, child: Text('FILE', style: head)),
                        Expanded(flex: 4, child: Text('RECORD', style: head)),
                        Expanded(flex: 2, child: Text('STATUS', style: head)),
                        Expanded(flex: 2, child: Text('SIZE', style: head)),
                        Expanded(flex: 3, child: Text('CAPTURED', style: head)),
                        const SizedBox(width: 40),
                      ],
                    ),
                  ),
                  for (final f in files)
                    InkWell(
                      onTap: f.documentId == null ? null : () => context.go(RoutePaths.viewerFor('${f.documentId}')),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(12, 7, 0, 7),
                        decoration: BoxDecoration(
                          border: Border(top: BorderSide(color: tokens.line)),
                        ),
                        child: Row(
                          children: [
                            if (canDelete) check(f),
                            Expanded(
                              flex: 5,
                              child: Row(
                                children: [
                                  Icon(_fileIcon(f.fileName), size: 18, color: tokens.accD),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(f.fileName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                                        Text(f.batchNo, style: TextStyle(fontSize: 10.5, color: tokens.ink3)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 4,
                              child: f.errorMessage != null && f.documentId == null
                                  ? Tooltip(
                                      message: f.errorMessage!,
                                      child: Text(f.errorMessage!, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: tokens.bad)),
                                    )
                                  : Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(f.recordNo ?? '—', style: TextStyle(fontSize: 12, color: tokens.accD, fontWeight: FontWeight.w600)),
                                        Text(
                                          [if (f.folderPath != null) f.folderPath!, if (f.retentionClass != null) 'Retention: ${f.retentionClass}'].join(' · '),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(fontSize: 10.5, color: tokens.ink3),
                                        ),
                                      ],
                                    ),
                            ),
                            Expanded(flex: 2, child: Align(alignment: Alignment.centerLeft, child: statusChip(f))),
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    [if (f.sizeBytes != null) formatBytes(f.sizeBytes!), if (f.pageCount != null) '${f.pageCount} p'].join(' · '),
                                    style: TextStyle(fontSize: 11.5, color: tokens.ink2),
                                  ),
                                  if (f.textChars != null)
                                    Tooltip(
                                      message: f.textChars! > 0
                                          ? 'Searchable: text was read from this file (OCR for scans and images).'
                                          : 'No text could be read from this file — it will not appear in text searches.',
                                      child: Text(
                                        f.textChars! > 0 ? 'Text recognised' : 'No text found',
                                        style: TextStyle(fontSize: 10.5, color: f.textChars! > 0 ? tokens.ok : tokens.warn),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Expanded(flex: 3, child: Text(_date(f.capturedAt), style: TextStyle(fontSize: 11.5, color: tokens.ink2))),
                            SizedBox(width: 40, child: menu(f)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _DeleteEntriesDialog extends StatefulWidget {
  const _DeleteEntriesDialog({required this.count, required this.filedRecords, this.label});

  final int count;
  final int filedRecords;
  final String? label;

  @override
  State<_DeleteEntriesDialog> createState() => _DeleteEntriesDialogState();
}

class _DeleteEntriesDialogState extends State<_DeleteEntriesDialog> {
  bool _withRecord = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final what = widget.label ?? '${widget.count} capture entries';
    return AlertDialog(
      title: Text('Delete $what?'),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'The entr${widget.count == 1 ? 'y is' : 'ies are'} removed from the capture log and the batch totals are recalculated. '
              'This is recorded in the audit trail.',
              style: TextStyle(fontSize: 13, color: tokens.ink2),
            ),
            if (widget.filedRecords > 0) ...[
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _withRecord,
                onChanged: (v) => setState(() => _withRecord = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                title: Text('Also move the ${widget.filedRecords == 1 ? 'record it filed' : '${widget.filedRecords} records they filed'} to the recycle bin'),
                subtitle: const Text('Archived, not erased — restorable from the Repository\'s recycle bin. Duplicates never remove the original record.'),
              ),
            ] else ...[
              const SizedBox(height: 10),
              Text('Records are kept — only the log entr${widget.count == 1 ? 'y goes' : 'ies go'}.', style: TextStyle(fontSize: 12, color: tokens.ink3)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: tokens.bad),
          onPressed: () => Navigator.pop(context, _withRecord),
          child: Text(widget.count == 1 ? 'Delete entry' : 'Delete ${widget.count} entries'),
        ),
      ],
    );
  }
}

IconData _fileIcon(String name) {
  final ext = name.split('.').last.toLowerCase();
  return switch (ext) {
    'pdf' => PhosphorIconsDuotone.filePdf,
    'png' || 'jpg' || 'jpeg' || 'tif' || 'tiff' || 'gif' || 'bmp' => PhosphorIconsDuotone.fileImage,
    'doc' || 'docx' => PhosphorIconsDuotone.fileDoc,
    'xls' || 'xlsx' || 'csv' => PhosphorIconsDuotone.fileXls,
    'txt' => PhosphorIconsDuotone.fileText,
    _ => PhosphorIconsDuotone.file,
  };
}

// ---------------------------------------------------------------------------
// Watched folder: the files on the server
// ---------------------------------------------------------------------------

class _ServerFolderView extends ConsumerStatefulWidget {
  const _ServerFolderView({required this.onChanged});

  final VoidCallback onChanged;

  @override
  ConsumerState<_ServerFolderView> createState() => _ServerFolderViewState();
}

class _ServerFolderViewState extends ConsumerState<_ServerFolderView> {
  String _area = 'inbox';
  bool _uploading = false;

  void _snack(String m) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _addFiles() async {
    final picked = await FilePicker.pickFiles();
    if (picked.isEmpty) return;
    setState(() => _uploading = true);
    try {
      final files = [for (final f in picked) (bytes: await f.readAsBytes(), fileName: f.name, mimeType: mimeTypeForExtension(extensionOf(f.name)))];
      final saved = await ref.read(captureBatchesApiProvider).addToWatchedFolder(files);
      ref.invalidate(watchedFolderFilesProvider);
      setState(() => _area = 'inbox');
      _snack('${saved.length} file(s) added — they\'re captured on the next check');
    } on ApiException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _download(String area, ServerFile f) async {
    try {
      final bytes = await ref.read(captureBatchesApiProvider).watchedFolderFileBytes(area, f.name);
      if (await saveBytes(bytes: bytes, fileName: f.name, mimeType: f.mimeType)) _snack('Saved ${f.name}');
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _delete(String area, ServerFile f) async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Delete ${f.name}?',
      body: area == 'inbox'
          ? 'It will not be captured. This removes the file from the server and cannot be undone.'
          : 'This removes the original file from the server and cannot be undone. Any record already created from it stays in the Repository.',
      okLabel: 'Delete',
      danger: true,
    );
    if (ok == null) return;
    try {
      await ref.read(captureBatchesApiProvider).deleteWatchedFolderFile(area, f.name);
      ref.invalidate(watchedFolderFilesProvider);
      _snack('${f.name} deleted');
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _requeue(String area, ServerFile f) async {
    try {
      await ref.read(captureBatchesApiProvider).requeueWatchedFolderFile(area, f.name);
      ref.invalidate(watchedFolderFilesProvider);
      _snack('${f.name} moved back to the inbox — it\'s captured on the next check');
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final async = ref.watch(watchedFolderFilesProvider);

    return async.when(
      loading: () => const Padding(padding: EdgeInsets.all(28), child: Center(child: CircularProgressIndicator())),
      error: (e, _) => Text(e is ApiException ? e.message : '$e', style: TextStyle(color: tokens.bad)),
      data: (data) {
        final files = data.area(_area);
        final counts = {'inbox': data.inboxCount, 'failed': data.failedCount, 'processed': data.processedCount};
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final (area, label) in const [('inbox', 'Waiting'), ('failed', 'Failed'), ('processed', 'Captured')])
                      ChoiceChip(
                        label: Text('$label  ${counts[area]}', style: const TextStyle(fontSize: 12)),
                        selected: _area == area,
                        onSelected: (_) => setState(() => _area = area),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
                OutlinedButton.icon(
                  onPressed: _uploading ? null : _addFiles,
                  icon: _uploading
                      ? const SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(PhosphorIconsRegular.plus, size: 15),
                  label: const Text('Add files to folder'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(PhosphorIconsRegular.hardDrives, size: 13, color: tokens.ink3),
                const SizedBox(width: 5),
                Expanded(
                  child: SelectableText(data.root, style: TextStyle(fontSize: 11, color: tokens.ink3, fontFamily: 'monospace')),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              switch (_area) {
                'inbox' => 'Files waiting to be captured. They\'re picked up automatically on the next check, or now with "Check now".',
                'failed' => 'Files that could not be captured. Fix the cause (shown under Captured files), then "Retry".',
                _ => 'Originals of files already captured, kept on the server.',
              },
              style: TextStyle(fontSize: 11.5, color: tokens.ink2),
            ),
            const SizedBox(height: 10),
            if (files.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 26),
                child: Column(
                  children: [
                    Icon(PhosphorIconsDuotone.folderOpen, size: 30, color: tokens.ink3),
                    const SizedBox(height: 8),
                    Text(_area == 'inbox' ? 'Nothing waiting.' : 'No files here.', style: TextStyle(color: tokens.ink2)),
                  ],
                ),
              )
            else
              Container(clipBehavior: context.ui.cardClip, 
                decoration: BoxDecoration(borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line)),
                child: Column(
                  children: [
                    for (var i = 0; i < files.length; i++)
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
                        decoration: BoxDecoration(
                          border: i == 0 ? null : Border(top: BorderSide(color: tokens.line)),
                        ),
                        child: Row(
                          children: [
                            Icon(_fileIcon(files[i].name), size: 18, color: tokens.accD),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(files[i].name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                                  Text('${formatBytes(files[i].size)} · ${_date(files[i].modifiedAt)}', style: TextStyle(fontSize: 10.5, color: tokens.ink3)),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Download',
                              icon: Icon(PhosphorIconsRegular.downloadSimple, size: 16, color: tokens.ink2),
                              onPressed: () => _download(_area, files[i]),
                            ),
                            if (_area != 'inbox')
                              IconButton(
                                tooltip: _area == 'failed' ? 'Retry capture' : 'Capture again',
                                icon: Icon(PhosphorIconsRegular.arrowCounterClockwise, size: 16, color: tokens.ink2),
                                onPressed: () => _requeue(_area, files[i]),
                              ),
                            IconButton(
                              tooltip: 'Delete from server',
                              icon: Icon(PhosphorIconsRegular.trash, size: 16, color: tokens.bad),
                              onPressed: () => _delete(_area, files[i]),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Batches
// ---------------------------------------------------------------------------

class _BatchesView extends ConsumerWidget {
  const _BatchesView({required this.source});

  final String source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final async = ref.watch(captureBatchListProvider);
    return async.when(
      loading: () => const Padding(padding: EdgeInsets.all(28), child: Center(child: CircularProgressIndicator())),
      error: (e, _) => Text(e is ApiException ? e.message : '$e', style: TextStyle(color: tokens.bad)),
      data: (all) {
        final batches = all
            .where((b) => source == 'uploads' ? (b.source == 'manual_upload' || b.source == 'device_upload') : b.source == source)
            .toList();
        if (batches.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Center(child: Text('No batches from this channel yet.', style: TextStyle(color: tokens.ink2))),
          );
        }
        return Container(clipBehavior: context.ui.cardClip, 
          decoration: BoxDecoration(borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line)),
          child: Column(
            children: [
              for (var i = 0; i < batches.length; i++)
                InkWell(
                  onTap: () => showDialog(context: context, builder: (_) => BatchDetailDialog(batchId: batches[i].id)),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      border: i == 0 ? null : Border(top: BorderSide(color: tokens.line)),
                    ),
                    child: Row(
                      children: [
                        Icon(PhosphorIconsDuotone.stack, size: 18, color: tokens.accD),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(batches[i].batchNo, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                              Text(
                                '${batches[i].documents} document(s) · ${batches[i].successRate.toStringAsFixed(0)}% success · ${batches[i].startedAt ?? ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 10.5, color: tokens.ink3),
                              ),
                            ],
                          ),
                        ),
                        StatusChip(
                          batches[i].status.replaceAll('_', ' '),
                          tone: batches[i].status == 'completed' ? StatusTone.ok : (batches[i].status == 'failed' ? StatusTone.bad : StatusTone.warn),
                        ),
                        Icon(PhosphorIconsRegular.caretRight, size: 13, color: tokens.ink3),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Filing a scan
// ---------------------------------------------------------------------------

class _FileScanDialog extends StatefulWidget {
  const _FileScanDialog({required this.fileName, required this.folders, required this.types, this.departments = const []});

  final String fileName;
  final List<FolderRow> folders;
  final List<DocumentTypeRow> types;
  final List<DepartmentRow> departments;

  static Future<({int folderId, int? documentTypeId, int? departmentId})?> show(
    BuildContext context, {
    required String fileName,
    required List<FolderRow> folders,
    required List<DocumentTypeRow> types,
    List<DepartmentRow> departments = const [],
  }) {
    return showDialog(
      context: context,
      builder: (_) => _FileScanDialog(fileName: fileName, folders: folders, types: types, departments: departments),
    );
  }

  @override
  State<_FileScanDialog> createState() => _FileScanDialogState();
}

class _FileScanDialogState extends State<_FileScanDialog> {
  late int _folderId = widget.folders.first.id;
  int? _typeId;
  int? _departmentId;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final folders = [...widget.folders]..sort((a, b) => a.path.compareTo(b.path));
    return AlertDialog(
      title: const Text('File the scan'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(PhosphorIconsDuotone.filePdf, size: 22, color: tokens.accD),
                const SizedBox(width: 8),
                Expanded(child: Text(widget.fileName, style: const TextStyle(fontWeight: FontWeight.w600))),
              ],
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: _folderId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Repository folder'),
              items: [for (final f in folders) DropdownMenuItem(value: f.id, child: Text(f.path, overflow: TextOverflow.ellipsis))],
              onChanged: (v) => setState(() => _folderId = v ?? _folderId),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              initialValue: _typeId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Document type'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Detect automatically')),
                for (final t in widget.types) DropdownMenuItem(value: t.id, child: Text(t.name, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => _typeId = v),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              initialValue: _departmentId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Department', isDense: true, helperText: '"All departments" makes the records visible to every department'),
              items: [
                const DropdownMenuItem(value: null, child: Text('All departments')),
                for (final d in widget.departments) DropdownMenuItem(value: d.id, child: Text(d.name, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => _departmentId = v),
            ),
            const SizedBox(height: 8),
            Text(
              'The scan is registered right away — encrypted, made searchable and given the next record number for its type.',
              style: TextStyle(fontSize: 11.5, color: tokens.ink2),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.of(context).pop((folderId: _folderId, documentTypeId: _typeId, departmentId: _departmentId)), child: const Text('Capture')),
      ],
    );
  }
}
