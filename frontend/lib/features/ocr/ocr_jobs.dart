import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/api/api_providers.dart';
import '../../core/models/document_record.dart';
import '../../core/theme/pspf_tokens.dart';
import '../../core/widgets/progress_view.dart';
import '../../core/widgets/result_dialog.dart';

/// One background OCR job (backend/services/ocrJobs.service.js).
class OcrJob {
  OcrJob(Map<String, dynamic> j)
      : id = j['id'] as int,
        documentId = j['document_id'] as int,
        status = '${j['status']}',
        progress = ((j['progress'] as num?) ?? 0).toInt(),
        pagesDone = ((j['pages_done'] as num?) ?? 0).toInt(),
        pagesTotal = (j['pages_total'] as num?)?.toInt(),
        charsFound = (j['chars_found'] as num?)?.toInt(),
        error = j['error'] as String?,
        recordNo = '${j['record_no'] ?? ''}',
        title = '${j['title'] ?? ''}',
        queuePosition = ((j['queue_position'] as num?) ?? 0).toInt();

  final int id;
  final int documentId;
  final String status;
  final int progress;
  final int pagesDone;
  final int? pagesTotal;
  final int? charsFound;
  final String? error;
  final String recordNo;
  final String title;
  final int queuePosition;

  bool get active => status == 'queued' || status == 'running';
  bool get failed => status == 'failed';
}

/// Mirrors backend/routes/ocr.routes.js.
class OcrApi {
  OcrApi(this._client);

  final ApiClient _client;

  Future<({List<OcrJob> jobs, List<int> denied, String message})> run(List<int> documentIds, {bool force = false}) async {
    final response = await _client.post('/api/ocr/jobs', data: {'documentIds': documentIds, 'force': force});
    final message = (response.data is Map ? (response.data as Map)['message'] : null) as String? ?? '';
    return _client.unwrap(response, (data) {
      final m = data as Map<String, dynamic>;
      return (
        jobs: ((m['jobs'] as List?) ?? const []).whereType<Map<String, dynamic>>().map(OcrJob.new).toList(),
        denied: ((m['denied'] as List?) ?? const []).map((e) => (e as num).toInt()).toList(),
        message: message,
      );
    });
  }

  Future<List<OcrJob>> status({List<int> jobIds = const [], List<int> documentIds = const []}) async {
    final response = await _client.get(
      '/api/ocr/jobs',
      queryParameters: {if (jobIds.isNotEmpty) 'ids': jobIds.join(','), if (documentIds.isNotEmpty) 'documentIds': documentIds.join(',')},
      offline: false,
    );
    return _client.unwrapList(response, OcrJob.new);
  }

  Future<void> cancel(int jobId) async {
    final response = await _client.delete('/api/ocr/jobs/$jobId');
    _client.unwrap(response, (_) => null);
  }
}

final ocrApiProvider = Provider<OcrApi>((ref) => OcrApi(ref.watch(apiClientProvider)));

/// Repository → Run OCR: queues the records and shows their progress.
Future<void> runOcrOn(BuildContext context, WidgetRef ref, List<DocumentRecord> docs) async {
  if (docs.isEmpty) return;
  final enabled = await ref.read(settingsApiProvider).getScanning().then((s) => s.ocrManualEnabled, onError: (_) => true);
  if (!context.mounted) return;
  if (!enabled) {
    await ResultDialog.showError(context, 'Running OCR on existing records is turned off. An administrator can turn it on in Settings → OCR & scanning.');
    return;
  }
  var force = false;
  final go = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setState) => AlertDialog(
        title: Text(docs.length == 1 ? 'Run OCR on ${docs.first.recordNo}?' : 'Run OCR on ${docs.length} records?'),
        content: SizedBox(
          width: 440,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('The text is read in the background — you can keep working and check progress here or in the record.'),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              value: force,
              onChanged: (v) => setState(() => force = v ?? false),
              title: const Text('OCR every page, even when the PDF already has text'),
              subtitle: const Text('For PDFs that mix typed and scanned pages. Slower.'),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('Run OCR')),
        ],
      ),
    ),
  );
  if (go != true || !context.mounted) return;
  try {
    final result = await ref.read(ocrApiProvider).run([for (final d in docs) d.id], force: force);
    if (!context.mounted) return;
    if (result.jobs.isEmpty) {
      await ResultDialog.showError(context, result.message.isEmpty ? 'Nothing was queued.' : result.message);
      return;
    }
    await showDialog<void>(context: context, builder: (_) => OcrProgressDialog(initial: result.jobs, deniedCount: result.denied.length));
  } on ApiException catch (e) {
    if (context.mounted) await ResultDialog.showError(context, e.message);
  }
}

/// Live progress of a set of OCR jobs (polled every 2 seconds while any is active).
class OcrProgressDialog extends ConsumerStatefulWidget {
  const OcrProgressDialog({super.key, required this.initial, this.deniedCount = 0});

  final List<OcrJob> initial;
  final int deniedCount;

  @override
  ConsumerState<OcrProgressDialog> createState() => _OcrProgressDialogState();
}

class _OcrProgressDialogState extends ConsumerState<OcrProgressDialog> {
  late List<OcrJob> _jobs = widget.initial;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _poll());
  }

  Future<void> _poll() async {
    if (!_jobs.any((j) => j.active)) {
      _timer?.cancel();
      return;
    }
    try {
      final fresh = await ref.read(ocrApiProvider).status(jobIds: [for (final j in _jobs) j.id]);
      if (mounted && fresh.isNotEmpty) setState(() => _jobs = fresh);
    } on ApiException {
      // Keep the last known state; the next tick tries again.
    }
  }

  Future<void> _retry(OcrJob job) async {
    try {
      final r = await ref.read(ocrApiProvider).run([job.documentId]);
      if (!mounted || r.jobs.isEmpty) return;
      setState(() => _jobs = [for (final j in _jobs) j.id == job.id ? r.jobs.first : j]);
      if (!(_timer?.isActive ?? false)) _timer = Timer.periodic(const Duration(seconds: 2), (_) => _poll());
    } on ApiException catch (e) {
      if (mounted) await ResultDialog.showError(context, e.message);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final done = _jobs.where((j) => j.status == 'done').length;
    final failed = _jobs.where((j) => j.failed).length;
    final overall = _jobs.isEmpty ? 0.0 : _jobs.fold<int>(0, (s, j) => s + (j.status == 'done' || j.failed || j.status == 'cancelled' ? 100 : j.progress)) / (_jobs.length * 100);
    return AlertDialog(
      title: const Text('OCR'),
      content: SizedBox(
        width: 560,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ProgressView(
            value: overall,
            label: '$done of ${_jobs.length} done${failed > 0 ? ' · $failed failed' : ''}',
            detail: widget.deniedCount > 0 ? '${widget.deniedCount} skipped — no edit access' : null,
            color: failed > 0 ? tokens.warn : tokens.acc,
          ),
          const SizedBox(height: 14),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 340),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _jobs.length,
              separatorBuilder: (_, _) => Divider(height: 1, color: tokens.line),
              itemBuilder: (_, i) {
                final j = _jobs[i];
                final (String text, Color color) = switch (j.status) {
                  'queued' => (j.queuePosition > 0 ? 'Waiting — ${j.queuePosition} ahead' : 'Waiting', tokens.ink3),
                  'running' => (j.pagesTotal != null ? 'Page ${j.pagesDone} of ${j.pagesTotal}' : 'Reading…', tokens.acc),
                  'done' => (j.charsFound == null || j.charsFound == 0 ? 'Done — no text found' : 'Done — ${j.charsFound} characters', tokens.ok),
                  'failed' => ('Failed: ${j.error ?? 'unknown error'}', tokens.bad),
                  _ => ('Cancelled', tokens.ink3),
                };
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    Expanded(
                      child: ProgressView(
                        compact: true,
                        value: j.status == 'done' || j.failed ? 1 : (j.status == 'running' ? j.progress / 100 : (j.status == 'queued' ? 0 : null)),
                        color: color,
                        label: '${j.recordNo} · ${j.title}',
                        detail: text,
                      ),
                    ),
                    if (j.failed) TextButton.icon(onPressed: () => _retry(j), icon: const Icon(Icons.refresh, size: 16), label: const Text('Retry')),
                    if (j.status == 'queued')
                      IconButton(
                        tooltip: 'Cancel',
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () async {
                          try {
                            await ref.read(ocrApiProvider).cancel(j.id);
                            await _poll();
                          } on ApiException catch (e) {
                            if (context.mounted) await ResultDialog.showError(context, e.message);
                          }
                        },
                      ),
                  ]),
                );
              },
            ),
          ),
        ]),
      ),
      actions: [
        Text(_jobs.any((j) => j.active) ? 'You can close this — OCR keeps running.' : '', style: TextStyle(fontSize: 11.5, color: tokens.ink3)),
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
      ],
    );
  }
}
