import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/access/access.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/pspf_tokens.dart';
import '../../../core/utils/mime_type.dart';
import '../clients_data.dart';
import '../clients_screen.dart' show clientDocumentsProvider;
import 'checklist_data.dart';
import 'checklist_naming.dart';
import 'client_checklist_screen.dart' show clientChecklistPath;

/// Drag and drop works on desktop and in the browser.
bool get _canDrop =>
    kIsWeb || defaultTargetPlatform == TargetPlatform.windows || defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.linux;

/// The client's checklist on the client panel: every required document as a
/// step, received or awaiting. Drop a file on a step (or click Upload) to
/// file it there; "Full view" opens the checklist screen.
class ClientChecklistSteps extends ConsumerStatefulWidget {
  const ClientChecklistSteps({super.key, required this.client});

  final ClientRow client;

  @override
  ConsumerState<ClientChecklistSteps> createState() => _ClientChecklistStepsState();
}

class _ClientChecklistStepsState extends ConsumerState<ClientChecklistSteps> {
  final _busy = <int>{};
  int? _hover;

  void _snack(String m) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  void _refresh() {
    final id = widget.client.id;
    ref.invalidate(clientPrimaryChecklistProvider(id));
    ref.invalidate(clientChecklistsProvider(id));
    ref.invalidate(clientDocumentsProvider(id));
    ref.invalidate(clientsListProvider);
  }

  Future<void> _pick(ClientChecklist c, ChecklistEntry e) async {
    final picked = await FilePicker.pickFile(dialogTitle: 'Upload ${e.label}', type: FileType.custom, allowedExtensions: checklistUploadExtensions);
    if (picked == null) return;
    await _send(c, e, picked.name, await picked.readAsBytes());
  }

  Future<void> _dropped(ClientChecklist c, ChecklistEntry e, List<DropItem> files) async {
    if (files.isEmpty) return;
    if (files.length > 1) _snack('One file per document — filing ${files.first.name}.');
    await _send(c, e, files.first.name, await files.first.readAsBytes());
  }

  Future<void> _send(ClientChecklist c, ChecklistEntry e, String name, List<int> bytes) async {
    final ext = fileExtension(name).replaceFirst('.', '').toLowerCase();
    if (!checklistUploadExtensions.contains(ext)) {
      return _snack('Checklist documents must be ${checklistUploadExtensions.map((x) => x.toUpperCase()).join(', ')}.');
    }
    if (e.isAvailable) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Replace ${e.label}?'),
          content: Text('${e.file?.storedFilename ?? 'The current file'} is already filed here. The new file becomes a new version.'),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Replace')),
          ],
        ),
      );
      if (replace != true) return;
    }
    setState(() => _busy.add(e.itemId));
    final api = ref.read(checklistsApiProvider);
    Future<ChecklistChange> upload({bool allowDuplicate = false}) => api.uploadFile(
      checklistId: c.id,
      itemId: e.itemId,
      bytes: bytes,
      originalName: name,
      mimeType: mimeTypeForExtension(extensionOf(name)),
      allowDuplicate: allowDuplicate,
    );
    try {
      try {
        _snack((await upload()).message);
      } on ApiException catch (err) {
        final existing = err.statusCode == 409 && err.rawErrors is Map ? (err.rawErrors as Map)['existingDocument'] : null;
        if (existing is! Map || !mounted) rethrow;
        final again = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('This file is already in the repository'),
            content: Text('It matches ${existing['recordNo'] ?? 'an existing record'} (${existing['title'] ?? ''}). File it under ${e.label} anyway?'),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Upload anyway')),
            ],
          ),
        );
        if (again == true) _snack((await upload(allowDuplicate: true)).message);
      }
      _refresh();
    } on ApiException catch (err) {
      _snack(err.message);
    } finally {
      if (mounted) setState(() => _busy.remove(e.itemId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final async = ref.watch(clientPrimaryChecklistProvider(widget.client.id));
    final canEdit = ref.watch(accessProvider).can('clients', 'edit');
    final canConfigure = ref.watch(accessProvider).can('clients', 'configure');

    Widget header(String title, {Widget? trailing}) => Container(
      color: tokens.surf2,
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.labelSmall, overflow: TextOverflow.ellipsis),
          ),
          ?trailing,
        ],
      ),
    );

    return async.when(
      loading: () => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [header('CHECKLIST'), const LinearProgressIndicator(minHeight: 2)]),
      error: (e, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header('CHECKLIST'),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(e is ApiException ? e.message : '$e', style: TextStyle(color: tokens.bad, fontSize: 12)),
          ),
        ],
      ),
      data: (c) {
        if (c == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header('CHECKLIST'),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'This client type has no checklist yet.${canConfigure ? '' : ' Ask an administrator to set one.'}',
                        style: TextStyle(fontSize: 12, color: tokens.ink3),
                      ),
                    ),
                    if (canConfigure) TextButton(onPressed: () => context.go('/settings?section=clients'), child: const Text('Set one')),
                  ],
                ),
              ),
            ],
          );
        }
        final entries = c.entries.where((e) => !e.retired).toList();
        final k = c.counters;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header(
              'CHECKLIST · ${c.type.name.toUpperCase()}',
              trailing: TextButton.icon(
                onPressed: () => context.go(clientChecklistPath(widget.client.id, c.id)),
                icon: const Icon(Icons.open_in_full, size: 14),
                label: const Text('Full view'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Text(
                '${k.mandatoryAvailable}/${k.mandatoryTotal} mandatory · ${k.available}/${k.total} received'
                '${canEdit && c.filingReady ? (_canDrop ? ' · drop a file on a document, or click Upload' : ' · click Upload on a document') : ''}',
                style: TextStyle(fontSize: 11.5, color: k.allMandatoryAvailable ? tokens.ok : tokens.ink2),
              ),
            ),
            if (!c.filingReady)
              Container(
                margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: tokens.warn.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                child: Text(
                  'Uploads are off until this checklist has a document type and folder (Settings → Clients → Checklist types).',
                  style: TextStyle(fontSize: 11.5, color: tokens.ink2),
                ),
              ),
            for (var i = 0; i < entries.length; i++) _step(c, entries[i], i, i == entries.length - 1, canEdit && c.filingReady),
            const SizedBox(height: 6),
          ],
        );
      },
    );
  }

  Widget _step(ClientChecklist c, ChecklistEntry e, int index, bool last, bool canUpload) {
    final tokens = context.tokens;
    final busy = _busy.contains(e.itemId);
    final hover = _hover == e.itemId;
    final done = e.isAvailable;
    final color = done ? tokens.ok : (e.isMandatory ? tokens.accD : tokens.ink3);

    final row = IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? tokens.ok : Colors.transparent,
                    border: Border.all(color: color, width: 1.6),
                  ),
                  child: busy
                      ? SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: color))
                      : done
                      ? const Icon(Icons.check, size: 14, color: Colors.white)
                      : Text(
                          '${e.itemNo ?? index + 1}',
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color),
                        ),
                ),
                if (!last) Expanded(child: Container(width: 1.6, color: done ? tokens.ok.withValues(alpha: 0.5) : tokens.line)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(10, 7, 4, 7),
              decoration: BoxDecoration(
                color: hover ? tokens.acc.withValues(alpha: 0.12) : (done ? tokens.ok.withValues(alpha: 0.05) : tokens.surf),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: hover ? tokens.accD : (done ? tokens.ok.withValues(alpha: 0.35) : tokens.line),
                  width: hover ? 1.6 : 1,
                  style: BorderStyle.solid,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(e.label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                            ),
                            if (!e.isMandatory) ...[const SizedBox(width: 6), Text('Optional', style: TextStyle(fontSize: 10.5, color: tokens.ink3))],
                          ],
                        ),
                        const SizedBox(height: 2),
                        if (hover)
                          Text(
                            'Drop to file here',
                            style: TextStyle(fontSize: 11.5, color: tokens.accD, fontWeight: FontWeight.w600),
                          )
                        else if (done && e.file != null)
                          InkWell(
                            onTap: () => context.go(RoutePaths.viewerFor('${e.file!.documentId}')),
                            child: Text(
                              '${e.file!.storedFilename}${e.file!.recordNo == null ? '' : ' · ${e.file!.recordNo}'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11.5, color: tokens.accD, decoration: TextDecoration.underline),
                            ),
                          )
                        else
                          Text(
                            e.isMandatory ? 'Awaiting document' : 'Not received (optional)',
                            style: TextStyle(fontSize: 11.5, color: e.isMandatory ? tokens.warn : tokens.ink3),
                          ),
                      ],
                    ),
                  ),
                  if (canUpload)
                    IconButton(
                      tooltip: done ? 'Replace file' : 'Upload',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(done ? Icons.sync : Icons.upload_file, size: 18, color: tokens.accD),
                      onPressed: busy ? null : () => _pick(c, e),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    if (!canUpload || !_canDrop) return Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: row);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: DropTarget(
        onDragEntered: (_) => setState(() => _hover = e.itemId),
        onDragExited: (_) => setState(() => _hover = _hover == e.itemId ? null : _hover),
        onDragDone: (d) {
          setState(() => _hover = null);
          if (!busy) _dropped(c, e, d.files);
        },
        child: row,
      ),
    );
  }
}
