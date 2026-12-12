import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/access/access.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/pspf_tokens.dart';
import '../../../core/theme/ui_config.dart';
import '../../../core/utils/file_saver/file_saver.dart';
import '../../../core/utils/mime_type.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/stat_grid.dart';
import '../clients_data.dart';
import '../clients_screen.dart' show clientDocumentsProvider;
import 'checklist_data.dart';
import 'checklist_naming.dart';

String clientChecklistPath(int clientId, int checklistId) => '/clients/$clientId/checklists/$checklistId';

/// One client's document checklist: the client header, live completion
/// counters, and a row per required document. Uploading under a row files
/// the document as a repository record with the standard name and marks
/// the row Available; removing it turns the row back to Missing.
class ClientChecklistScreen extends ConsumerStatefulWidget {
  const ClientChecklistScreen({super.key, required this.clientId, required this.checklistId});

  final int clientId;
  final int checklistId;

  @override
  ConsumerState<ClientChecklistScreen> createState() => _ClientChecklistScreenState();
}

class _ClientChecklistScreenState extends ConsumerState<ClientChecklistScreen> {
  ClientChecklist? _checklist;
  String? _error;
  final _busy = <int>{};
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ClientChecklistScreen old) {
    super.didUpdateWidget(old);
    if (old.checklistId != widget.checklistId) {
      _checklist = null;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final c = await ref.read(checklistsApiProvider).get(widget.checklistId);
      if (mounted) setState(() => _checklist = c);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _snack(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Applies a change's refreshed checklist and refreshes what else shows it.
  void _applied(ChecklistChange change) {
    setState(() => _checklist = change.checklist);
    ref.invalidate(clientChecklistsProvider(widget.clientId));
    ref.invalidate(clientDocumentsProvider(widget.clientId));
    ref.invalidate(clientsListProvider);
    _snack(change.message);
  }

  Future<void> _withBusy(int itemId, Future<void> Function() work) async {
    setState(() => _busy.add(itemId));
    try {
      await work();
    } on ApiException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy.remove(itemId));
    }
  }

  Future<void> _upload(ChecklistEntry entry) async {
    final c = _checklist!;
    final picked = await FilePicker.pickFile(dialogTitle: 'Upload ${entry.label}', type: FileType.custom, allowedExtensions: checklistUploadExtensions);
    if (picked == null || !mounted) return;
    final ext = fileExtension(picked.name);
    if (!checklistUploadExtensions.contains(ext.replaceFirst('.', ''))) {
      _snack('Checklist items take ${checklistUploadExtensions.map((e) => e.toUpperCase()).join(', ')} files');
      return;
    }
    final naming = await showChecklistNameDialog(context, checklist: c, entry: entry, ext: ext, originalName: picked.name);
    if (naming == null) return;
    final bytes = await picked.readAsBytes();
    await _withBusy(entry.itemId, () async {
      final api = ref.read(checklistsApiProvider);
      Future<ChecklistChange> send({bool allowDuplicate = false}) => api.uploadFile(
        checklistId: c.id,
        itemId: entry.itemId,
        bytes: bytes,
        originalName: picked.name,
        mimeType: mimeTypeForExtension(extensionOf(picked.name)),
        fileName: naming.fileName,
        sanitize: naming.sanitize,
        allowDuplicate: allowDuplicate,
      );
      try {
        _applied(await send());
      } on ApiException catch (e) {
        final existing = e.statusCode == 409 && e.rawErrors is Map ? (e.rawErrors as Map)['existingDocument'] : null;
        if (existing is! Map || !mounted) rethrow;
        final again = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('This file is already in the repository'),
            content: Text('It matches ${existing['recordNo'] ?? 'an existing record'} (${existing['title'] ?? ''}). File it again under ${entry.label}?'),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
              ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Upload anyway')),
            ],
          ),
        );
        if (again == true) _applied(await send(allowDuplicate: true));
      }
    });
  }

  Future<void> _rename(ChecklistEntry entry) async {
    final c = _checklist!;
    final file = entry.file!;
    final naming = await showChecklistNameDialog(
      context,
      checklist: c,
      entry: entry,
      ext: fileExtension(file.storedFilename),
      currentName: file.storedFilename,
      originalName: file.originalFilename,
    );
    if (naming == null) return;
    await _withBusy(entry.itemId, () async {
      _applied(await ref.read(checklistsApiProvider).renameFile(checklistId: c.id, itemId: entry.itemId, fileName: naming.fileName, sanitize: naming.sanitize));
    });
  }

  Future<void> _remove(ChecklistEntry entry) async {
    final c = _checklist!;
    var archive = true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('Remove ${entry.file!.storedFilename}?'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('"${entry.label}" goes back to Missing.'),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: archive,
                  onChanged: (v) => setLocal(() => archive = v ?? true),
                  title: const Text('Also move the record to the recycle bin'),
                  subtitle: Text('Untick to keep ${entry.file!.recordNo ?? 'the record'} in the repository, still linked to the client.'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: context.tokens.bad, foregroundColor: Colors.white),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Remove'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await _withBusy(entry.itemId, () async {
      _applied(await ref.read(checklistsApiProvider).removeFile(checklistId: c.id, itemId: entry.itemId, archiveRecord: archive));
    });
  }

  Future<void> _download(ChecklistEntry entry) async {
    final file = entry.file!;
    await _withBusy(entry.itemId, () async {
      final content = await ref.read(documentsApiProvider).content(file.documentId, download: true);
      final saved = await saveBytes(bytes: content.bytes, fileName: content.fileName ?? file.storedFilename, mimeType: content.contentType);
      if (saved) _snack('Saved ${content.fileName ?? file.storedFilename}');
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final c = _checklist;
    final canEdit = ref.watch(accessProvider).can('clients', 'edit');

    Widget body;
    if (_error != null) {
      body = ErrorState(message: _error!, onRetry: _load);
    } else if (c == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final entries = [
        for (final e in c.entries)
          if (switch (_filter) {
            'missing' => !e.isAvailable && !e.retired,
            'mandatory' => e.isMandatory && !e.retired,
            'available' => e.isAvailable,
            _ => true,
          })
            e,
      ];
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CounterBar(counters: c.counters),
          if (!c.filingReady)
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: tokens.warn.withValues(alpha: 0.1), borderRadius: context.ui.cardRadius),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: tokens.warn, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Uploads are refused until "${c.type.name}" has a repository folder and document type (Clients → Checklist types).',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              SegmentedButton<String>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: const [
                  ButtonSegment(value: 'all', label: Text('All')),
                  ButtonSegment(value: 'missing', label: Text('Missing')),
                  ButtonSegment(value: 'mandatory', label: Text('Mandatory')),
                  ButtonSegment(value: 'available', label: Text('Available')),
                ],
                selected: {_filter},
                onSelectionChanged: (s) => setState(() => _filter = s.first),
              ),
              const Spacer(),
              Text('Files are named ${c.type.namingPattern}', style: TextStyle(fontSize: 11.5, color: tokens.ink3)),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Container(
              clipBehavior: context.ui.cardClip,
              decoration: BoxDecoration(color: tokens.surf, borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line)),
              child: entries.isEmpty
                  ? EmptyState(message: c.entries.isEmpty ? 'This checklist type has no documents yet.' : 'Nothing matches this filter.')
                  : ListView.separated(
                      itemCount: entries.length,
                      separatorBuilder: (_, _) => Divider(height: 1, color: tokens.line),
                      itemBuilder: (context, i) => _EntryRow(
                        entry: entries[i],
                        busy: _busy.contains(entries[i].itemId),
                        canEdit: canEdit,
                        onUpload: () => _upload(entries[i]),
                        onRename: () => _rename(entries[i]),
                        onRemove: () => _remove(entries[i]),
                        onDownload: () => _download(entries[i]),
                        onPreview: () => context.push(RoutePaths.viewerFor('${entries[i].file!.documentId}')),
                      ),
                    ),
            ),
          ),
        ],
      );
    }

    return Padding(
      padding: context.ui.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(clientId: widget.clientId, checklist: c, onSwitch: (id) => context.go(clientChecklistPath(widget.clientId, id))),
          const SizedBox(height: 12),
          Expanded(child: body),
        ],
      ),
    );
  }
}

/// Client context: name, code, the checklist type, and the client's other checklists.
class _Header extends ConsumerWidget {
  const _Header({required this.clientId, required this.checklist, required this.onSwitch});

  final int clientId;
  final ClientChecklist? checklist;
  final ValueChanged<int> onSwitch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final c = checklist;
    final others = ref.watch(clientChecklistsProvider(clientId)).valueOrNull ?? const <ClientChecklist>[];
    Widget fact(String label, String value) => Padding(
      padding: const EdgeInsets.only(right: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: TextStyle(fontSize: 10.5, color: tokens.ink3, letterSpacing: 0.4)),
          SelectableText(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.surf,
        borderRadius: context.ui.cardRadius,
        border: Border(
          top: BorderSide(color: tokens.acc, width: 3),
          left: BorderSide(color: tokens.line),
          right: BorderSide(color: tokens.line),
          bottom: BorderSide(color: tokens.line),
        ),
      ),
      child: Row(
        children: [
          IconButton(tooltip: 'Back to Clients', icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/clients')),
          const SizedBox(width: 8),
          if (c == null)
            const Expanded(child: Text('Loading checklist…'))
          else ...[
            fact('Client name', c.clientName),
            fact('Client code', c.clientCode ?? '—'),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('CHECKLIST TYPE', style: TextStyle(fontSize: 10.5, color: tokens.ink3, letterSpacing: 0.4)),
                  if (others.length > 1)
                    DropdownButton<int>(
                      value: c.id,
                      isDense: true,
                      underline: const SizedBox.shrink(),
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tokens.ink),
                      items: [
                        for (final o in others) DropdownMenuItem(value: o.id, child: Text('${o.type.name}  (${o.counters.available}/${o.counters.total})')),
                      ],
                      onChanged: (id) {
                        if (id != null && id != c.id) onSwitch(id);
                      },
                    )
                  else
                    Text(c.type.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            if (!c.type.isActive) TagChip('type inactive', color: tokens.ink3),
          ],
        ],
      ),
    );
  }
}

/// The live completion counters.
class _CounterBar extends StatelessWidget {
  const _CounterBar({required this.counters});

  final ChecklistCounters counters;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final allMandatory = counters.allMandatoryAvailable;
    final mandatoryColor = allMandatory ? tokens.ok : tokens.bad;

    Widget card({required Widget child}) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: tokens.surf, borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line)),
        child: child,
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        card(
          child: Row(
            children: [
              Icon(allMandatory ? Icons.verified : Icons.rule, color: mandatoryColor, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Text(
                        '${counters.mandatoryAvailable} / ${counters.mandatoryTotal} Mandatory Available',
                        key: ValueKey('m${counters.mandatoryAvailable}/${counters.mandatoryTotal}'),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (allMandatory)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: tokens.ok, borderRadius: context.ui.radius('radiusChip')),
                        child: const Text(
                          'All Mandatory Available',
                          style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                      )
                    else
                      Text(
                        '${counters.mandatoryTotal - counters.mandatoryAvailable} mandatory still missing',
                        style: TextStyle(fontSize: 12, color: tokens.bad),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Text(
                        '${counters.available} / ${counters.total} Total Documents Available',
                        key: ValueKey('t${counters.available}/${counters.total}'),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  Text(
                    '${(counters.fraction * 100).round()}%',
                    style: TextStyle(fontWeight: FontWeight.w700, color: tokens.accD),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TweenAnimationBuilder<double>(
                tween: Tween(end: counters.fraction),
                duration: const Duration(milliseconds: 350),
                builder: (context, v, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: v,
                    minHeight: 8,
                    backgroundColor: tokens.surf2,
                    color: counters.available == counters.total && counters.total > 0 ? tokens.ok : tokens.acc,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text('Optional: ${counters.optionalAvailable} / ${counters.optionalTotal}', style: TextStyle(fontSize: 11.5, color: tokens.ink3)),
            ],
          ),
        ),
      ],
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({
    required this.entry,
    required this.busy,
    required this.canEdit,
    required this.onUpload,
    required this.onRename,
    required this.onRemove,
    required this.onDownload,
    required this.onPreview,
  });

  final ChecklistEntry entry;
  final bool busy;
  final bool canEdit;
  final VoidCallback onUpload;
  final VoidCallback onRename;
  final VoidCallback onRemove;
  final VoidCallback onDownload;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final file = entry.file;
    final available = entry.isAvailable;
    final statusColor = available ? tokens.ok : (entry.isMandatory ? tokens.bad : tokens.ink3);

    return Container(
      color: entry.retired ? tokens.surf2 : null,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Text(entry.itemNo == null ? '—' : '${entry.itemNo}.', style: TextStyle(color: tokens.ink3, fontSize: 12)),
          ),
          Icon(available ? Icons.check_circle : Icons.radio_button_unchecked, color: statusColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.label,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    TagChip(entry.isMandatory ? 'Mandatory' : 'Optional', color: entry.isMandatory ? tokens.bad : tokens.info),
                    if (entry.retired) ...[const SizedBox(width: 4), TagChip('no longer required', color: tokens.ink3)],
                  ],
                ),
                if (entry.description != null) Text(entry.description!, style: TextStyle(fontSize: 11.5, color: tokens.ink3)),
              ],
            ),
          ),
          SizedBox(
            width: 92,
            child: Align(
              alignment: Alignment.centerLeft,
              child: TagChip(available ? 'Available' : (file != null && file.recordGone ? 'Record removed' : 'Missing'), color: statusColor),
            ),
          ),
          Expanded(
            flex: 4,
            child: file == null
                ? Text(
                    'Will be saved as ${entry.suggestedBasename}',
                    style: TextStyle(fontSize: 11.5, color: tokens.ink3, fontStyle: FontStyle.italic),
                    overflow: TextOverflow.ellipsis,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        file.storedFilename,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        [
                          if (file.recordNo != null) file.recordNo!,
                          if ((file.versionNo ?? 1) > 1) 'v${file.versionNo}',
                          'from ${file.originalFilename}',
                          if (file.uploadedByName != null) 'by ${file.uploadedByName}',
                        ].join(' · '),
                        style: TextStyle(fontSize: 11, color: tokens.ink3),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
          ),
          const SizedBox(width: 8),
          if (busy)
            const SizedBox(
              width: 120,
              child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))),
            )
          else
            SizedBox(
              width: 120,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (!available && canEdit && !entry.retired)
                    ElevatedButton.icon(
                      onPressed: onUpload,
                      icon: const Icon(Icons.upload_file, size: 16),
                      label: const Text('Upload'),
                      style: ElevatedButton.styleFrom(visualDensity: VisualDensity.compact),
                    ),
                  if (available) IconButton(tooltip: 'Preview', icon: const Icon(Icons.visibility_outlined, size: 18), onPressed: onPreview),
                  if (file != null)
                    PopupMenuButton<String>(
                      tooltip: 'More',
                      icon: const Icon(Icons.more_vert, size: 18),
                      onSelected: (v) => switch (v) {
                        'download' => onDownload(),
                        'replace' => onUpload(),
                        'rename' => onRename(),
                        'remove' => onRemove(),
                        _ => null,
                      },
                      itemBuilder: (_) => [
                        if (available)
                          const PopupMenuItem(
                            value: 'download',
                            child: ListTile(dense: true, leading: Icon(Icons.download_outlined), title: Text('Download')),
                          ),
                        if (canEdit && available && !entry.retired)
                          const PopupMenuItem(
                            value: 'replace',
                            child: ListTile(dense: true, leading: Icon(Icons.swap_horiz), title: Text('Replace (new version)')),
                          ),
                        if (canEdit && available)
                          const PopupMenuItem(
                            value: 'rename',
                            child: ListTile(dense: true, leading: Icon(Icons.drive_file_rename_outline), title: Text('Rename')),
                          ),
                        if (canEdit)
                          const PopupMenuItem(
                            value: 'remove',
                            child: ListTile(dense: true, leading: Icon(Icons.delete_outline), title: Text('Remove')),
                          ),
                      ],
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Name preview / editor used before an upload and to rename after one:
/// adjust the client name, client code or document label parts of the
/// type's pattern, toggle sanitizing, or type a name outright.
Future<({String fileName, bool sanitize})?> showChecklistNameDialog(
  BuildContext context, {
  required ClientChecklist checklist,
  required ChecklistEntry entry,
  required String ext,
  String? currentName,
  String? originalName,
}) => showDialog(
  context: context,
  builder: (_) => _NameDialog(checklist: checklist, entry: entry, ext: ext, currentName: currentName, originalName: originalName),
);

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.checklist, required this.entry, required this.ext, this.currentName, this.originalName});

  final ClientChecklist checklist;
  final ChecklistEntry entry;
  final String ext;
  final String? currentName;
  final String? originalName;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _clientName = TextEditingController(text: widget.checklist.clientName);
  late final _clientCode = TextEditingController(text: widget.checklist.clientCode ?? '');
  late final _docType = TextEditingController(text: widget.entry.label);
  late final _full = TextEditingController();
  late bool _sanitize = widget.checklist.type.sanitizeNames;

  /// Once the user types in the full-name box, the parts stop overwriting it.
  bool _customised = false;

  bool get _renaming => widget.currentName != null;

  @override
  void initState() {
    super.initState();
    if (_renaming) {
      final ext = widget.ext;
      final name = widget.currentName!;
      _full.text = ext.isNotEmpty && name.toLowerCase().endsWith(ext) ? name.substring(0, name.length - ext.length) : name;
      _customised = true;
    } else {
      _full.text = _fromParts();
    }
  }

  @override
  void dispose() {
    for (final c in [_clientName, _clientCode, _docType, _full]) {
      c.dispose();
    }
    super.dispose();
  }

  String _fromParts() => buildChecklistBaseName(
    widget.checklist.type.namingPattern,
    clientName: _clientName.text,
    clientCode: _clientCode.text,
    documentType: _docType.text,
    checklistType: widget.checklist.type.name,
    itemNo: widget.entry.itemNo,
    sanitize: _sanitize,
  );

  void _partsChanged() {
    setState(() {
      _full.text = _fromParts();
      _customised = false;
    });
  }

  String get _finalName => finalChecklistFileName(_full.text, widget.ext, sanitize: _sanitize);

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final unsafe = !_sanitize && RegExp(r'[:*?"<>|]').hasMatch(_full.text);
    return AlertDialog(
      title: Text(_renaming ? 'Rename ${widget.entry.label}' : 'Upload ${widget.entry.label}'),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.originalName != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text('Original file: ${widget.originalName}', style: TextStyle(fontSize: 12, color: tokens.ink3)),
              ),
            Text('Name parts (pattern ${widget.checklist.type.namingPattern})', style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _clientName,
                    decoration: const InputDecoration(labelText: 'Client name', isDense: true),
                    onChanged: (_) => _partsChanged(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _clientCode,
                    decoration: const InputDecoration(labelText: 'Client code', isDense: true),
                    onChanged: (_) => _partsChanged(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _docType,
                    decoration: const InputDecoration(labelText: 'Document type', isDense: true),
                    onChanged: (_) => _partsChanged(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _full,
              autofocus: _renaming,
              decoration: InputDecoration(
                labelText: 'File name',
                isDense: true,
                suffixText: widget.ext,
                helperText: _customised && !_renaming ? 'Edited by hand — change a part above to go back to the pattern' : null,
              ),
              onChanged: (_) => setState(() => _customised = true),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              value: _sanitize,
              onChanged: (v) => setState(() {
                _sanitize = v;
                if (!_customised) _full.text = _fromParts();
              }),
              title: const Text('Replace characters file systems refuse'),
              subtitle: const Text(r': * ? " < > |  become "-" (/ and \ always do)'),
            ),
            if (unsafe) Text('Some characters in this name can\'t be used on Windows.', style: TextStyle(fontSize: 12, color: tokens.warn)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: tokens.surf2, borderRadius: context.ui.radius('radiusChip')),
              child: Row(
                children: [
                  Icon(Icons.description_outlined, size: 16, color: tokens.accD),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SelectableText(_finalName, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        if (!_renaming)
          TextButton(
            onPressed: () => setState(() {
              _clientName.text = widget.checklist.clientName;
              _clientCode.text = widget.checklist.clientCode ?? '';
              _docType.text = widget.entry.label;
              _sanitize = widget.checklist.type.sanitizeNames;
              _full.text = _fromParts();
              _customised = false;
            }),
            child: const Text('Reset'),
          ),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ElevatedButton(
          autofocus: !_renaming,
          onPressed: () => Navigator.of(context).pop((fileName: _finalName, sanitize: _sanitize)),
          child: Text(_renaming ? 'Rename' : 'Upload'),
        ),
      ],
    );
  }
}
