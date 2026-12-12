import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/access/access.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/theme/pspf_tokens.dart';
import '../../../core/theme/ui_config.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/stat_grid.dart';
import '../../repository/providers/repository_providers.dart';
import 'checklist_data.dart';
import 'checklist_naming.dart';

final _selectedTypeProvider = StateProvider.autoDispose<int?>((ref) => null);

/// Checklist type builder: admins create any business / checklist type
/// (Company, Sole Trader, Stokvel, Trust…) and the documents it asks for,
/// each Mandatory or Optional, in order. Nothing here is hard-coded — every
/// type and item comes from the database.
class ChecklistTypesScreen extends ConsumerWidget {
  const ChecklistTypesScreen({super.key, this.embedded = false});

  /// Shown inside Settings → Clients: no page padding, title or back button.
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final canConfigure = ref.watch(accessProvider).can('clients', 'configure');
    final typesAsync = ref.watch(checklistTypesProvider);
    final selectedId = ref.watch(_selectedTypeProvider);
    final types = typesAsync.valueOrNull ?? const <ChecklistType>[];
    final selected = types.where((t) => t.id == selectedId).firstOrNull ?? (selectedId == null ? types.firstOrNull : null);

    return Padding(
      padding: embedded ? EdgeInsets.zero : context.ui.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (!embedded) ...[
                IconButton(tooltip: 'Back to Clients', icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/clients')),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!embedded) Text('Checklist types', style: Theme.of(context).textTheme.titleLarge),
                    Text(
                      'Business types and the documents each one needs from a client — mark each Mandatory or Optional, drag to reorder',
                      style: TextStyle(fontSize: 12, color: tokens.ink2),
                    ),
                  ],
                ),
              ),
              if (canConfigure)
                ElevatedButton.icon(
                  onPressed: () => _newType(context, ref, types),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('New checklist type'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: typesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => ErrorState(message: e is ApiException ? e.message : '$e', onRetry: () => ref.invalidate(checklistTypesProvider)),
              data: (_) {
                if (types.isEmpty) {
                  return EmptyState(
                    message: 'No checklist types yet. Create one (e.g. Company, Sole Trader, Stokvel, Trust) and list the documents it needs.',
                    action: canConfigure ? ElevatedButton(onPressed: () => _newType(context, ref, types), child: const Text('New checklist type')) : null,
                  );
                }
                final editor = selected == null
                    ? const EmptyState(message: 'Choose a checklist type to edit it.')
                    : _TypeEditor(key: ValueKey(selected.id), typeId: selected.id, canConfigure: canConfigure);
                return LayoutBuilder(
                  builder: (context, box) => box.maxWidth < 760
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              height: 200,
                              child: _TypeList(types: types, selectedId: selected?.id),
                            ),
                            const SizedBox(height: 10),
                            Expanded(child: editor),
                          ],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: box.maxWidth < 1100 ? 250 : 300,
                              child: _TypeList(types: types, selectedId: selected?.id),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: editor),
                          ],
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _newType(BuildContext context, WidgetRef ref, List<ChecklistType> existing) async {
    final created = await showDialog<ChecklistType>(
      context: context,
      builder: (_) => _NewTypeDialog(existing: existing),
    );
    if (created == null) return;
    ref.invalidate(checklistTypesProvider);
    ref.read(_selectedTypeProvider.notifier).state = created.id;
  }
}

class _TypeList extends ConsumerWidget {
  const _TypeList({required this.types, required this.selectedId});

  final List<ChecklistType> types;
  final int? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    return Container(
      clipBehavior: context.ui.cardClip,
      decoration: BoxDecoration(color: tokens.surf, borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line)),
      child: ListView.separated(
        itemCount: types.length,
        separatorBuilder: (_, _) => Divider(height: 1, color: tokens.line),
        itemBuilder: (context, i) {
          final t = types[i];
          return ListTile(
            selected: t.id == selectedId,
            selectedTileColor: tokens.sel,
            leading: Icon(Icons.checklist_rtl, color: t.isActive ? tokens.accD : tokens.ink3),
            title: Text(
              t.name,
              style: TextStyle(fontWeight: FontWeight.w600, color: t.isActive ? null : tokens.ink3),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  TagChip('${t.itemCount} docs'),
                  TagChip('${t.mandatoryCount} mandatory', color: tokens.bad),
                  if (t.clientCount > 0) TagChip('${t.clientCount} clients', icon: Icons.business_outlined),
                  if (!t.isActive) TagChip('inactive', color: tokens.ink3),
                  if (t.folderId == null) TagChip('no folder', color: tokens.warn, icon: Icons.warning_amber_rounded),
                ],
              ),
            ),
            onTap: () => ref.read(_selectedTypeProvider.notifier).state = t.id,
          );
        },
      ),
    );
  }
}

/// Create a type from scratch, or as a copy of an existing one.
class _NewTypeDialog extends ConsumerStatefulWidget {
  const _NewTypeDialog({required this.existing});

  final List<ChecklistType> existing;

  @override
  ConsumerState<_NewTypeDialog> createState() => _NewTypeDialogState();
}

class _NewTypeDialogState extends ConsumerState<_NewTypeDialog> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  int? _copyFrom;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Give the checklist type a name');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final api = ref.read(checklistsApiProvider);
      final type = _copyFrom != null
          ? await api.duplicateType(_copyFrom!, name)
          : await api.createType({'name': name, 'description': _description.text.trim()});
      if (mounted) Navigator.of(context).pop(type);
    } on ApiException catch (e) {
      setState(() {
        _saving = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New checklist type'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Name *', hintText: 'e.g. Company, Sole Trader, Stokvel, Trust', isDense: true),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _description,
              decoration: const InputDecoration(labelText: 'Description', isDense: true),
              maxLines: 2,
            ),
            if (widget.existing.isNotEmpty) ...[
              const SizedBox(height: 10),
              DropdownButtonFormField<int?>(
                initialValue: _copyFrom,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Start from', isDense: true),
                items: [
                  const DropdownMenuItem(value: null, child: Text('An empty checklist')),
                  for (final t in widget.existing) DropdownMenuItem(value: t.id, child: Text('A copy of ${t.name} (${t.itemCount} docs)')),
                ],
                onChanged: (v) => setState(() => _copyFrom = v),
              ),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(_error!, style: TextStyle(color: context.tokens.bad)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ElevatedButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Creating…' : 'Create')),
      ],
    );
  }
}

/// Edits one type: details, where uploads are filed, the naming pattern, and the items.
class _TypeEditor extends ConsumerStatefulWidget {
  const _TypeEditor({super.key, required this.typeId, required this.canConfigure});

  final int typeId;
  final bool canConfigure;

  @override
  ConsumerState<_TypeEditor> createState() => _TypeEditorState();
}

class _TypeEditorState extends ConsumerState<_TypeEditor> {
  ChecklistType? _type;
  String? _loadError;
  bool _busy = false;
  bool _dirty = false;

  final _name = TextEditingController();
  final _description = TextEditingController();
  final _pattern = TextEditingController();
  final _newItem = TextEditingController();
  final _newItemFocus = FocusNode();
  int? _documentTypeId;
  int? _folderId;
  bool _sanitize = true;
  bool _active = true;
  bool _newItemMandatory = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [_name, _description, _pattern, _newItem]) {
      c.dispose();
    }
    _newItemFocus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final t = await ref.read(checklistsApiProvider).getType(widget.typeId);
      if (mounted) _apply(t, resetFields: true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _loadError = e.message);
    }
  }

  void _apply(ChecklistType t, {bool resetFields = false}) {
    setState(() {
      _type = t;
      if (resetFields) {
        _name.text = t.name;
        _description.text = t.description ?? '';
        _pattern.text = t.namingPattern;
        _documentTypeId = t.documentTypeId;
        _folderId = t.folderId;
        _sanitize = t.sanitizeNames;
        _active = t.isActive;
        _dirty = false;
      }
    });
  }

  void _snack(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Runs a change that answers with the updated type.
  Future<void> _run(Future<ChecklistType> Function(ChecklistsApi api) change, {String? done, bool resetFields = false}) async {
    setState(() => _busy = true);
    try {
      final t = await change(ref.read(checklistsApiProvider));
      _apply(t, resetFields: resetFields);
      ref.invalidate(checklistTypesProvider);
      if (done != null) _snack(done);
    } on ApiException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveDetails() async {
    final patternError = validateNamingPattern(_pattern.text);
    if (patternError != null) {
      _snack(patternError);
      return;
    }
    await _run(
      (api) => api.updateType(widget.typeId, {
        'name': _name.text.trim(),
        'description': _description.text.trim(),
        'documentTypeId': _documentTypeId,
        'folderId': _folderId,
        'namingPattern': _pattern.text.trim(),
        'sanitizeNames': _sanitize,
        'isActive': _active,
      }),
      done: 'Checklist type saved',
      resetFields: true,
    );
  }

  Future<void> _addItem() async {
    final label = _newItem.text.trim();
    if (label.isEmpty) return;
    await _run((api) => api.addItem(widget.typeId, {'label': label, 'isMandatory': _newItemMandatory}));
    _newItem.clear();
    _newItemFocus.requestFocus();
  }

  Future<void> _reorder(int oldIndex, int newIndex) async {
    final t = _type!;
    final items = [...t.items];
    if (newIndex > oldIndex) newIndex -= 1;
    items.insert(newIndex, items.removeAt(oldIndex));
    // Show the new order straight away; the server's answer confirms it.
    setState(() => _type = t._withItems(items));
    await _run((api) => api.reorderItems(widget.typeId, [for (final i in items) i.id]));
  }

  Future<void> _editItem(ChecklistTypeItem item) async {
    final fields = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _ItemDialog(item: item),
    );
    if (fields == null) return;
    await _run((api) => api.updateItem(widget.typeId, item.id, fields));
  }

  Future<void> _deleteItem(ChecklistTypeItem item) async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Remove "${item.label}"?',
      body: 'New checklists won\'t ask for it. Clients who already uploaded it keep their file.',
      okLabel: 'Remove',
      danger: true,
    );
    if (ok == null) return;
    await _run((api) => api.deleteItem(widget.typeId, item.id));
  }

  Future<void> _deleteType() async {
    final t = _type!;
    final ok = await ConfirmDialog.show(
      context,
      title: 'Delete "${t.name}"?',
      body: t.clientCount > 0
          ? '${t.clientCount} client checklist(s) use it, so it will be deactivated instead: hidden from new checklists, existing ones keep working.'
          : 'It has no client checklists, so it is deleted with its ${t.itemCount} item(s).',
      okLabel: t.clientCount > 0 ? 'Deactivate' : 'Delete',
      danger: true,
    );
    if (ok == null) return;
    try {
      final message = await ref.read(checklistsApiProvider).deleteType(t.id);
      ref.read(_selectedTypeProvider.notifier).state = null;
      ref.invalidate(checklistTypesProvider);
      _snack(message);
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _duplicate() async {
    final name = await ConfirmDialog.show(
      context,
      title: 'Duplicate "${_type!.name}"',
      fieldLabel: 'Name of the copy',
      initialFieldValue: '${_type!.name} (copy)',
      okLabel: 'Duplicate',
    );
    if (name == null || name.trim().isEmpty) return;
    try {
      final copy = await ref.read(checklistsApiProvider).duplicateType(_type!.id, name.trim());
      ref.invalidate(checklistTypesProvider);
      ref.read(_selectedTypeProvider.notifier).state = copy.id;
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  void _insertToken(String token) {
    final sel = _pattern.selection;
    final text = _pattern.text;
    final at = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    final insert = '{$token}';
    _pattern.value = TextEditingValue(
      text: text.replaceRange(at, end, insert),
      selection: TextSelection.collapsed(offset: at + insert.length),
    );
    setState(() => _dirty = true);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    if (_loadError != null) return ErrorState(message: _loadError!, onRetry: _load);
    final t = _type;
    if (t == null) return const Center(child: CircularProgressIndicator());
    final docTypes = ref.watch(documentTypesProvider).valueOrNull ?? const [];
    final folders = ref.watch(foldersProvider).valueOrNull ?? const [];
    final edit = widget.canConfigure;
    final sample = t.items.firstOrNull?.label ?? 'Form J';
    final preview = buildChecklistBaseName(
      _pattern.text.isEmpty ? ChecklistType.defaultNamingPattern : _pattern.text,
      clientName: 'Beketela Investment',
      clientCode: '2232',
      documentType: sample,
      checklistType: _name.text,
      itemNo: 1,
      sanitize: _sanitize,
    );
    final patternError = validateNamingPattern(_pattern.text);
    void changed() => setState(() => _dirty = true);

    Widget section(String title, List<Widget> children, {Widget? trailing}) => Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: tokens.surf, borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: Theme.of(context).textTheme.labelLarge)),
              ?trailing,
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );

    return Stack(
      children: [
        ListView(
          children: [
            section(
              'DETAILS',
              [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _name,
                        enabled: edit,
                        decoration: const InputDecoration(labelText: 'Name', isDense: true),
                        onChanged: (_) => changed(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Active', style: TextStyle(fontSize: 12)),
                        Switch(
                          value: _active,
                          onChanged: edit
                              ? (v) => setState(() {
                                  _active = v;
                                  _dirty = true;
                                })
                              : null,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _description,
                  enabled: edit,
                  decoration: const InputDecoration(labelText: 'Description', isDense: true),
                  onChanged: (_) => changed(),
                ),
              ],
              trailing: edit
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton.icon(
                          onPressed: _busy ? null : _duplicate,
                          icon: const Icon(Icons.copy_all_outlined, size: 16),
                          label: const Text('Duplicate'),
                        ),
                        TextButton.icon(
                          onPressed: _busy ? null : _deleteType,
                          style: TextButton.styleFrom(foregroundColor: tokens.bad),
                          icon: const Icon(Icons.delete_outline, size: 16),
                          label: const Text('Delete'),
                        ),
                      ],
                    )
                  : null,
            ),
            section('WHERE UPLOADS ARE FILED', [
              Text(
                'Each uploaded document becomes a repository record in this folder, linked to the client. Items can use their own document type.',
                style: TextStyle(fontSize: 12, color: tokens.ink2),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      initialValue: docTypes.any((d) => d.id == _documentTypeId) ? _documentTypeId : null,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Repository document type', isDense: true),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('—')),
                        for (final d in docTypes)
                          DropdownMenuItem(
                            value: d.id,
                            child: Text('${d.name} (${d.code})', overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: edit
                          ? (v) => setState(() {
                              _documentTypeId = v;
                              _dirty = true;
                            })
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      initialValue: folders.any((f) => f.id == _folderId) ? _folderId : null,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Folder', isDense: true),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('—')),
                        for (final f in folders)
                          DropdownMenuItem(
                            value: f.id,
                            child: Text(f.path, overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: edit
                          ? (v) => setState(() {
                              _folderId = v;
                              _dirty = true;
                            })
                          : null,
                    ),
                  ),
                ],
              ),
              if (_folderId == null || (_documentTypeId == null && t.items.any((i) => i.documentTypeId == null)))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, size: 16, color: tokens.warn),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text('Uploads are refused until a folder and a document type are set.', style: TextStyle(fontSize: 12, color: tokens.warn)),
                      ),
                    ],
                  ),
                ),
            ]),
            section('FILE NAMING', [
              TextField(
                controller: _pattern,
                enabled: edit,
                decoration: InputDecoration(labelText: 'Naming pattern', isDense: true, errorText: patternError, helperText: 'Click a token to insert it'),
                onChanged: (_) => changed(),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final e in checklistNamingTokens.entries)
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      label: Text('{${e.key}}', style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace')),
                      tooltip: e.value,
                      onPressed: edit ? () => _insertToken(e.key) : null,
                    ),
                ],
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: _sanitize,
                onChanged: edit
                    ? (v) => setState(() {
                        _sanitize = v;
                        _dirty = true;
                      })
                    : null,
                title: const Text('Replace characters file systems refuse'),
                subtitle: const Text(r'/ \ : * ? " < > |  become "-"; spaces and underscores are kept. / and \ are always replaced.'),
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: tokens.surf2, borderRadius: context.ui.radius('radiusChip')),
                child: Row(
                  children: [
                    Icon(Icons.description_outlined, size: 16, color: tokens.accD),
                    const SizedBox(width: 8),
                    Text('Example: ', style: TextStyle(fontSize: 12, color: tokens.ink3)),
                    Expanded(
                      child: SelectableText('$preview.pdf', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
            ]),
            if (edit && _dirty)
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ElevatedButton.icon(
                    onPressed: _busy ? null : _saveDetails,
                    icon: const Icon(Icons.save_outlined, size: 16),
                    label: const Text('Save changes'),
                  ),
                ),
              ),
            section('REQUIRED DOCUMENTS (${t.items.length})', [
              if (t.items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text('No documents yet — add the first one below.', style: TextStyle(color: tokens.ink3)),
                ),
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: t.items.length,
                onReorder: edit ? _reorder : (_, _) {},
                itemBuilder: (context, i) {
                  final item = t.items[i];
                  return Container(
                    key: ValueKey(item.id),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: tokens.line)),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        if (edit)
                          ReorderableDragStartListener(
                            index: i,
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Icon(Icons.drag_indicator, size: 18, color: tokens.ink3),
                            ),
                          )
                        else
                          const SizedBox(width: 8),
                        SizedBox(
                          width: 28,
                          child: Text('${i + 1}.', style: TextStyle(color: tokens.ink3, fontSize: 12)),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                              if (item.description != null || item.documentTypeName != null)
                                Text(
                                  [item.description, if (item.documentTypeName != null) 'Filed as ${item.documentTypeName}'].whereType<String>().join(' · '),
                                  style: TextStyle(fontSize: 11, color: tokens.ink3),
                                ),
                            ],
                          ),
                        ),
                        TagChip(item.isMandatory ? 'Mandatory' : 'Optional', color: item.isMandatory ? tokens.bad : tokens.info),
                        Tooltip(
                          message: item.isMandatory ? 'Mandatory — switch off to make it Optional' : 'Optional — switch on to make it Mandatory',
                          child: Switch(
                            value: item.isMandatory,
                            onChanged: edit && !_busy ? (v) => _run((api) => api.updateItem(widget.typeId, item.id, {'isMandatory': v})) : null,
                          ),
                        ),
                        if (edit) ...[
                          IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit_outlined, size: 18), onPressed: _busy ? null : () => _editItem(item)),
                          IconButton(
                            tooltip: 'Remove',
                            icon: Icon(Icons.delete_outline, size: 18, color: tokens.bad),
                            onPressed: _busy ? null : () => _deleteItem(item),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
              if (edit) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newItem,
                        focusNode: _newItemFocus,
                        decoration: const InputDecoration(
                          isDense: true,
                          prefixIcon: Icon(Icons.add, size: 18),
                          hintText: 'Add a document, e.g. Form J, Certificate of Incorporation, Trading License',
                        ),
                        onSubmitted: (_) => _addItem(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: Text(_newItemMandatory ? 'Mandatory' : 'Optional'),
                      selected: _newItemMandatory,
                      onSelected: (v) => setState(() => _newItemMandatory = v),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(onPressed: _busy ? null : _addItem, child: const Text('Add')),
                  ],
                ),
              ],
            ]),
          ],
        ),
        if (_busy) const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator(minHeight: 2)),
      ],
    );
  }
}

extension on ChecklistType {
  /// This type with [items] in a new order (for the optimistic reorder).
  ChecklistType _withItems(List<ChecklistTypeItem> items) => ChecklistType(
    id: id,
    name: name,
    description: description,
    documentTypeId: documentTypeId,
    documentTypeName: documentTypeName,
    folderId: folderId,
    folderPath: folderPath,
    namingPattern: namingPattern,
    sanitizeNames: sanitizeNames,
    isActive: isActive,
    itemCount: items.length,
    mandatoryCount: mandatoryCount,
    clientCount: clientCount,
    items: items,
  );
}

/// Edit an item's label, description, requirement and (optional) own document type.
class _ItemDialog extends ConsumerStatefulWidget {
  const _ItemDialog({required this.item});

  final ChecklistTypeItem item;

  @override
  ConsumerState<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends ConsumerState<_ItemDialog> {
  late final _label = TextEditingController(text: widget.item.label);
  late final _description = TextEditingController(text: widget.item.description ?? '');
  late bool _mandatory = widget.item.isMandatory;
  late int? _documentTypeId = widget.item.documentTypeId;

  @override
  void dispose() {
    _label.dispose();
    _description.dispose();
    super.dispose();
  }

  void _save() {
    if (_label.text.trim().isEmpty) return;
    Navigator.of(context).pop(<String, dynamic>{
      'label': _label.text.trim(),
      'description': _description.text.trim(),
      'isMandatory': _mandatory,
      'documentTypeId': _documentTypeId,
    });
  }

  @override
  Widget build(BuildContext context) {
    final docTypes = ref.watch(documentTypesProvider).valueOrNull ?? const [];
    return AlertDialog(
      title: const Text('Edit document'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _label,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Document label *', helperText: 'Also the {document_type} part of the file name', isDense: true),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _description,
              decoration: const InputDecoration(labelText: 'Guidance for the person uploading', isDense: true),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int?>(
              initialValue: docTypes.any((d) => d.id == _documentTypeId) ? _documentTypeId : null,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'File as document type', helperText: 'Leave empty to use the checklist type\'s', isDense: true),
              items: [
                const DropdownMenuItem(value: null, child: Text('Same as the checklist type')),
                for (final d in docTypes) DropdownMenuItem(value: d.id, child: Text('${d.name} (${d.code})')),
              ],
              onChanged: (v) => setState(() => _documentTypeId = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _mandatory,
              onChanged: (v) => setState(() => _mandatory = v),
              title: Text(_mandatory ? 'Mandatory' : 'Optional'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ElevatedButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
