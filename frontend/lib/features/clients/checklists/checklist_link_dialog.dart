import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/models/document_record.dart';
import '../../../core/theme/pspf_tokens.dart';
import '../../../core/widgets/result_dialog.dart';
import '../../../core/widgets/stat_grid.dart';
import '../clients_data.dart';
import 'checklist_data.dart';

/// Where a file goes: a client, and optionally one item of one of its checklists.
typedef ChecklistTarget = ({int clientId, String clientName, int? checklistId, int? itemId, String? itemLabel, String? fileName});

final _autoRenameProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(settingsApiProvider).getScanning().then((s) => s.checklistAutoRename, onError: (_) => false),
);

/// Picks a client and (optionally) a checklist item. Used by Repository →
/// "File under client checklist…" and by Smart Upload rows. The file is
/// renamed only if a name is typed here or Settings → OCR & scanning →
/// "Rename checklist files automatically" is on.
class ChecklistLinkDialog extends ConsumerStatefulWidget {
  const ChecklistLinkDialog({super.key, this.initialClientId, this.requireItem = false, this.title = 'File under a client'});

  final int? initialClientId;

  /// Repository linking needs an item; Smart Upload may link the client only.
  final bool requireItem;
  final String title;

  static Future<ChecklistTarget?> show(BuildContext context, {int? initialClientId, bool requireItem = false, String title = 'File under a client'}) =>
      showDialog<ChecklistTarget>(
        context: context,
        builder: (_) => ChecklistLinkDialog(initialClientId: initialClientId, requireItem: requireItem, title: title),
      );

  @override
  ConsumerState<ChecklistLinkDialog> createState() => _ChecklistLinkDialogState();
}

class _ChecklistLinkDialogState extends ConsumerState<ChecklistLinkDialog> {
  int? _clientId;
  int? _checklistId;
  int? _itemId;
  final _name = TextEditingController();

  @override
  void initState() {
    super.initState();
    _clientId = widget.initialClientId;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final clients = ref.watch(clientsListProvider);
    final autoRename = ref.watch(_autoRenameProvider).valueOrNull ?? false;
    // One checklist per client: the client's own (opened from its type if needed).
    final primary = _clientId == null ? null : ref.watch(clientPrimaryChecklistProvider(_clientId!));
    final checklist = primary?.valueOrNull;
    _checklistId = checklist?.id;
    final entries = checklist?.entries.where((e) => !e.retired).toList() ?? const <ChecklistEntry>[];
    final entry = entries.where((e) => e.itemId == _itemId).firstOrNull;
    final client = clients.valueOrNull?.where((c) => c.id == _clientId).firstOrNull;

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              clients.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text(e is ApiException ? e.message : '$e', style: TextStyle(color: tokens.bad)),
                data: (list) => DropdownButtonFormField<int>(
                  initialValue: list.any((c) => c.id == _clientId) ? _clientId : null,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Client'),
                  items: [
                    for (final c in list)
                      DropdownMenuItem(
                        value: c.id,
                        child: Text(c.displayName, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => setState(() {
                    _clientId = v;
                    _checklistId = null;
                    _itemId = null;
                  }),
                ),
              ),
              if (primary != null) ...[
                const SizedBox(height: 12),
                primary.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text(e is ApiException ? e.message : '$e', style: TextStyle(color: tokens.bad)),
                  data: (c) => c == null
                      ? Text(
                          widget.requireItem
                              ? 'This client has no checklist — its client type has none. Set one in Settings → Clients.'
                              : 'This client has no checklist; the file is linked to the client only.',
                          style: TextStyle(fontSize: 12, color: tokens.ink3),
                        )
                      : Row(
                          children: [
                            Icon(Icons.checklist_rtl, size: 16, color: tokens.accD),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${c.type.name} · ${c.counters.available}/${c.counters.total} received',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                ),
              ],
              if (checklist != null) ...[
                const SizedBox(height: 12),
                Text(
                  widget.requireItem ? 'DOCUMENT' : 'DOCUMENT (optional — leave unselected to link to the client only)',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                const SizedBox(height: 4),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: RadioGroup<int>(
                    groupValue: _itemId,
                    onChanged: (v) => setState(() => _itemId = v),
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final e in entries)
                          RadioListTile<int>(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            value: e.itemId,
                            title: Row(
                              children: [
                                Flexible(child: Text(e.label, overflow: TextOverflow.ellipsis)),
                                const SizedBox(width: 6),
                                TagChip(e.isMandatory ? 'Mandatory' : 'Optional', color: e.isMandatory ? tokens.warn : tokens.ink3),
                              ],
                            ),
                            subtitle: Text(
                              e.isAvailable ? 'Available — ${e.file?.storedFilename ?? ''} (will be replaced)' : 'Missing',
                              style: TextStyle(fontSize: 11, color: e.isAvailable ? tokens.ok : tokens.ink3),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (entry != null) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _name,
                    decoration: InputDecoration(
                      labelText: 'File name (optional)',
                      hintText: autoRename ? entry.suggestedBasename : 'Keeps its own name',
                      helperText: autoRename
                          ? 'Left empty: named "${entry.suggestedBasename}" (automatic renaming is on)'
                          : 'Left empty: the file keeps its own name (automatic renaming is off in Settings)',
                      helperMaxLines: 2,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          onPressed: client == null || (widget.requireItem && entry == null)
              ? null
              : () => Navigator.of(context).pop<ChecklistTarget>((
                  clientId: client.id,
                  clientName: client.displayName,
                  checklistId: entry == null ? null : _checklistId,
                  itemId: entry?.itemId,
                  itemLabel: entry?.label,
                  fileName: _name.text.trim().isEmpty ? null : _name.text.trim(),
                )),
          child: const Text('Choose'),
        ),
      ],
    );
  }
}

/// Repository → "File under client checklist…": links one record to a checklist item.
Future<void> fileRecordUnderChecklist(BuildContext context, WidgetRef ref, DocumentRecord doc, {VoidCallback? onDone}) async {
  final target = await ChecklistLinkDialog.show(context, initialClientId: doc.clientId, requireItem: true, title: 'File ${doc.recordNo} under a checklist');
  if (target == null || target.checklistId == null || target.itemId == null || !context.mounted) return;
  try {
    final change = await ref
        .read(checklistsApiProvider)
        .linkDocument(checklistId: target.checklistId!, itemId: target.itemId!, documentId: doc.id, fileName: target.fileName);
    ref.invalidate(clientChecklistsProvider(target.clientId));
    ref.invalidate(clientPrimaryChecklistProvider(target.clientId));
    onDone?.call();
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(change.message)));
  } on ApiException catch (e) {
    if (context.mounted) await ResultDialog.showError(context, e.message);
  }
}
