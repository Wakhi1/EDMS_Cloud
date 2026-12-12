import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/pspf_tokens.dart';
import '../../core/theme/ui_config.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/result_dialog.dart';
import '../../core/widgets/stat_grid.dart';
import 'checklists/checklist_data.dart';
import 'clients_data.dart';

// ── Models ──────────────────────────────────────────────────────────────

/// An identifier captured for clients (National ID, Passport, Tax ID, ...).
class IdentifierTypeDef {
  IdentifierTypeDef(Map<String, dynamic> j)
    : id = (j['id'] as num).toInt(),
      name = '${j['name']}',
      appliesTo = '${j['applies_to'] ?? 'both'}',
      kind = '${j['kind'] ?? 'text'}',
      uniqueness = '${j['uniqueness'] ?? 'warn'}',
      pattern = j['pattern'] as String?,
      hint = j['hint'] as String?,
      isActive = j['is_active'] != false && j['is_active'] != 0,
      valueCount = ((j['value_count'] as num?) ?? 0).toInt();

  final int id;
  final String name;

  /// 'individual' | 'organisation' | 'both'
  final String appliesTo;

  /// 'text' | 'phone' | 'email'
  final String kind;

  /// What another client holding the same value means: 'block' | 'warn' | 'none'.
  final String uniqueness;
  final String? pattern;
  final String? hint;
  final bool isActive;
  final int valueCount;

  bool appliesToCategory(String category) => appliesTo == 'both' || appliesTo == category;
}

/// A kind of client (Individual, Company, Church, Agent, ...) and the identifiers it asks for.
class ClientTypeDef {
  ClientTypeDef(Map<String, dynamic> j)
    : id = (j['id'] as num).toInt(),
      name = '${j['name']}',
      category = '${j['category'] ?? 'organisation'}',
      description = j['description'] as String?,
      isActive = j['is_active'] != false && j['is_active'] != 0,
      clientCount = ((j['client_count'] as num?) ?? 0).toInt(),
      identifiers = [
        for (final i in (j['identifiers'] as List? ?? const []).whereType<Map>())
          (identifierTypeId: (i['identifier_type_id'] as num).toInt(), name: '${i['name']}', required: i['is_required'] == true),
      ],
      checklists = [
        for (final c in (j['checklists'] as List? ?? const []).whereType<Map>())
          (checklistTypeId: (c['checklist_type_id'] as num).toInt(), name: '${c['name']}'),
      ];

  final int id;
  final String name;

  /// 'individual' | 'organisation'
  final String category;
  final String? description;
  final bool isActive;
  final int clientCount;
  final List<({int identifierTypeId, String name, bool required})> identifiers;

  /// Checklists a new client of this type starts with.
  final List<({int checklistTypeId, String name})> checklists;
}

typedef ClientConfig = ({List<ClientTypeDef> types, List<IdentifierTypeDef> identifierTypes});

final clientConfigProvider = FutureProvider.autoDispose<ClientConfig>((ref) async {
  final m = await ref.watch(clientsApiProvider).config();
  return (
    types: (m['types'] as List? ?? const []).whereType<Map<String, dynamic>>().map(ClientTypeDef.new).toList(),
    identifierTypes: (m['identifierTypes'] as List? ?? const []).whereType<Map<String, dynamic>>().map(IdentifierTypeDef.new).toList(),
  );
});

/// GET /api/clients/:id (with identifiers).
final clientDetailProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, int>((ref, id) => ref.watch(clientsApiProvider).get(id));

String clientMatchSummary(Map<String, dynamic> match) {
  final clients = (match['clients'] as List? ?? const []).whereType<Map>().map(
    (c) => c['client_code'] == null ? '${c['name']}' : '${c['name']} (${c['client_code']})',
  );
  return '${match['identifier_name']} ${match['value']} is also on ${clients.join(', ')}';
}

// ── Identifier fields in the client form ────────────────────────────────

/// The identifier inputs for a client of [type]: its own identifiers first
/// (required ones marked *), then any other identifier the user adds. Each
/// value is checked against other clients as it is typed — a value that
/// must be unique and is already taken shows in red (the save will be
/// refused); a "warn" identifier shows in amber.
class ClientIdentifierFields extends ConsumerStatefulWidget {
  const ClientIdentifierFields({super.key, required this.config, required this.type, required this.values, required this.onChanged, this.excludeClientId});

  final ClientConfig config;
  final ClientTypeDef? type;

  /// identifier type id → value.
  final Map<int, String> values;
  final ValueChanged<Map<int, String>> onChanged;
  final int? excludeClientId;

  @override
  ConsumerState<ClientIdentifierFields> createState() => _ClientIdentifierFieldsState();
}

class _ClientIdentifierFieldsState extends ConsumerState<ClientIdentifierFields> {
  final _controllers = <int, TextEditingController>{};
  final _extra = <int>{};
  final _matches = <int, Map<String, dynamic>>{};
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _extra.addAll(widget.values.keys.where((k) => widget.values[k]!.isNotEmpty));
    _scheduleCheck(immediate: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controller(int id) => _controllers.putIfAbsent(id, () => TextEditingController(text: widget.values[id] ?? ''));

  void _scheduleCheck({bool immediate = false}) {
    _debounce?.cancel();
    _debounce = Timer(Duration(milliseconds: immediate ? 0 : 600), () async {
      final list = [
        for (final e in widget.values.entries)
          if (e.value.trim().isNotEmpty) (identifierTypeId: e.key, value: e.value.trim()),
      ];
      if (list.isEmpty) {
        if (mounted) setState(_matches.clear);
        return;
      }
      try {
        final found = await ref.read(clientsApiProvider).checkIdentifiers(list, excludeClientId: widget.excludeClientId);
        if (!mounted) return;
        setState(() {
          _matches
            ..clear()
            ..addAll({for (final m in found) (m['identifier_type_id'] as num).toInt(): m});
        });
      } on ApiException {
        // The save checks again.
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final type = widget.type;
    final category = type?.category ?? 'organisation';
    final byId = {for (final t in widget.config.identifierTypes) t.id: t};
    final own = type?.identifiers.where((i) => byId[i.identifierTypeId]?.isActive ?? false).toList() ?? const [];
    final ownIds = {for (final i in own) i.identifierTypeId};
    final extras = _extra.where((id) => !ownIds.contains(id) && byId.containsKey(id)).toList();
    final addable = widget.config.identifierTypes
        .where((t) => t.isActive && t.appliesToCategory(category) && !ownIds.contains(t.id) && !_extra.contains(t.id))
        .toList();

    Widget field(IdentifierTypeDef t, {required bool required, bool removable = false}) {
      final match = _matches[t.id];
      final blocked = match != null && match['uniqueness'] == 'block';
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: _controller(t.id),
          keyboardType: t.kind == 'phone' ? TextInputType.phone : (t.kind == 'email' ? TextInputType.emailAddress : TextInputType.text),
          decoration: InputDecoration(
            isDense: true,
            labelText: '${t.name}${required ? ' *' : ''}',
            helperText: match == null ? t.hint : null,
            errorText: match == null ? null : '${blocked ? 'Already used — ' : 'Possible duplicate — '}${clientMatchSummary(match)}',
            errorStyle: TextStyle(color: blocked ? tokens.bad : tokens.warn),
            errorMaxLines: 3,
            prefixIcon: Icon(
              t.uniqueness == 'block'
                  ? Icons.fingerprint
                  : (t.kind == 'phone' ? Icons.phone_outlined : (t.kind == 'email' ? Icons.mail_outline : Icons.badge_outlined)),
              size: 18,
            ),
            suffixIcon: removable
                ? IconButton(
                    tooltip: 'Remove',
                    icon: const Icon(Icons.close, size: 16),
                    onPressed: () {
                      setState(() => _extra.remove(t.id));
                      widget.onChanged({...widget.values, t.id: ''});
                      _scheduleCheck();
                    },
                  )
                : null,
          ),
          onChanged: (v) {
            widget.onChanged({...widget.values, t.id: v});
            _scheduleCheck();
          },
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('IDENTIFIERS', style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(width: 6),
            Tooltip(
              message: 'Used to spot the same person or organisation registered twice. Identifiers marked with a fingerprint must be unique.',
              child: Icon(Icons.info_outline, size: 14, color: tokens.ink3),
            ),
            const Spacer(),
            if (addable.isNotEmpty)
              PopupMenuButton<int>(
                tooltip: 'Add an identifier',
                onSelected: (id) => setState(() => _extra.add(id)),
                itemBuilder: (_) => [for (final t in addable) PopupMenuItem(value: t.id, child: Text(t.name))],
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add, size: 16, color: tokens.acc),
                    Text(
                      'Add identifier',
                      style: TextStyle(color: tokens.acc, fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (own.isEmpty && extras.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              type == null ? 'Pick a client type first.' : 'This client type asks for no identifiers.',
              style: TextStyle(fontSize: 12, color: tokens.ink3),
            ),
          ),
        for (final i in own) field(byId[i.identifierTypeId]!, required: i.required),
        for (final id in extras) field(byId[id]!, required: false, removable: true),
      ],
    );
  }
}

/// After a save that went through with "warn" matches.
Future<void> showDuplicateWarnings(BuildContext context, List<Map<String, dynamic>> warnings) {
  final tokens = context.tokens;
  return showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      icon: Icon(Icons.warning_amber_rounded, color: tokens.warn),
      title: const Text('Saved — possible duplicate'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('These identifiers are also on other clients. The client was saved and is flagged; the match is in the audit trail.'),
            const SizedBox(height: 10),
            for (final w in warnings) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('• ${clientMatchSummary(w)}')),
          ],
        ),
      ),
      actions: [FilledButton(onPressed: () => Navigator.of(c).pop(), child: const Text('OK'))],
    ),
  );
}

// ── Client detail: identifiers ─────────────────────────────────────────

class ClientIdentifiersPanel extends ConsumerWidget {
  const ClientIdentifiersPanel({super.key, required this.clientId});

  final int clientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final async = ref.watch(clientDetailProvider(clientId));
    final ids = (async.valueOrNull?['identifiers'] as List? ?? const []).whereType<Map<String, dynamic>>().toList();
    if (async.isLoading && ids.isEmpty) return const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator());
    if (ids.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('IDENTIFIERS', style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 4),
          for (final i in ids)
            Builder(
              builder: (context) {
                final shared = (i['shared_with'] as List? ?? const []).whereType<Map>().toList();
                final blocked = i['uniqueness'] == 'block';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 130,
                        child: Text('${i['name']}', style: TextStyle(fontSize: 12, color: tokens.ink2)),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SelectableText('${i['value']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            if (shared.isNotEmpty)
                              Text(
                                'Also on: ${shared.map((c) => c['name']).join(', ')}',
                                style: TextStyle(fontSize: 11, color: blocked ? tokens.bad : tokens.warn, fontWeight: FontWeight.w600),
                              ),
                          ],
                        ),
                      ),
                      if (shared.isNotEmpty) Icon(Icons.flag, size: 15, color: blocked ? tokens.bad : tokens.warn),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

// ── Configuration screen ──────────────────────────────────────────────

/// Clients → Client types & identifiers (needs Clients "configure").
class ClientTypesScreen extends ConsumerWidget {
  const ClientTypesScreen({super.key, this.embedded = false, this.initialTab = 0});

  /// Shown inside Settings → Clients: no page padding or title.
  final bool embedded;
  final int initialTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final async = ref.watch(clientConfigProvider);
    return Padding(
      padding: embedded ? EdgeInsets.zero : context.ui.pagePadding,
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(message: e is ApiException ? e.message : '$e', onRetry: () => ref.invalidate(clientConfigProvider)),
        data: (config) => embedded
            ? (initialTab == 0 ? _TypesTab(config: config) : _IdentifiersTab(config: config))
            : DefaultTabController(
                length: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Clients / Configuration', style: Theme.of(context).textTheme.labelSmall),
                    Text('Client types & identifiers', style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      'What kinds of clients you register, and which identifiers each must have. Identifiers are checked across all clients to catch '
                      'the same person or organisation registered twice.',
                      style: TextStyle(fontSize: 12, color: tokens.ink2),
                    ),
                    const SizedBox(height: 10),
                    const TabBar(
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      tabs: [
                        Tab(text: 'Client types'),
                        Tab(text: 'Identifiers'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _TypesTab(config: config),
                          _IdentifiersTab(config: config),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _TypesTab extends ConsumerWidget {
  const _TypesTab({required this.config});

  final ClientConfig config;

  Future<void> _edit(BuildContext context, WidgetRef ref, ClientTypeDef? t) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _TypeEditor(config: config, existing: t),
    );
    if (saved == true) ref.invalidate(clientConfigProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton.icon(onPressed: () => _edit(context, ref, null), icon: const Icon(Icons.add, size: 16), label: const Text('New client type')),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.separated(
            itemCount: config.types.length,
            separatorBuilder: (_, _) => Divider(height: 1, color: tokens.line),
            itemBuilder: (context, i) {
              final t = config.types[i];
              return ListTile(
                leading: Icon(t.category == 'individual' ? Icons.person_outline : Icons.business_outlined, color: t.isActive ? tokens.accD : tokens.ink3),
                title: Row(
                  children: [
                    Text(
                      t.name,
                      style: TextStyle(fontWeight: FontWeight.w600, color: t.isActive ? null : tokens.ink3),
                    ),
                    const SizedBox(width: 8),
                    TagChip(t.category == 'individual' ? 'Individual' : 'Organisation', color: tokens.info),
                    if (!t.isActive) ...[const SizedBox(width: 6), TagChip('Off', color: tokens.ink3)],
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [if (t.identifiers.isEmpty) 'No identifiers', for (final i in t.identifiers) '${i.name}${i.required ? ' *' : ''}'].join(' · '),
                      style: TextStyle(fontSize: 11.5, color: tokens.ink2),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(Icons.checklist_rtl, size: 13, color: t.checklists.isEmpty ? tokens.ink3 : tokens.ok),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            t.checklists.isEmpty ? 'No starting checklist' : 'Checklist: ${t.checklists.first.name}',
                            style: TextStyle(fontSize: 11.5, color: t.checklists.isEmpty ? tokens.ink3 : tokens.ink),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${t.clientCount} clients', style: TextStyle(fontSize: 11.5, color: tokens.ink3)),
                    IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _edit(context, ref, t)),
                    IconButton(
                      tooltip: 'Delete',
                      icon: Icon(Icons.delete_outline, size: 18, color: tokens.bad),
                      onPressed: () async {
                        final ok = await ConfirmDialog.show(context, title: 'Delete "${t.name}"?', okLabel: 'Delete', danger: true);
                        if (ok == null) return;
                        try {
                          await ref.read(clientsApiProvider).deleteClientType(t.id);
                          ref.invalidate(clientConfigProvider);
                        } on ApiException catch (e) {
                          if (context.mounted) await ResultDialog.showError(context, e.message);
                        }
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TypeEditor extends ConsumerStatefulWidget {
  const _TypeEditor({required this.config, this.existing});

  final ClientConfig config;
  final ClientTypeDef? existing;

  @override
  ConsumerState<_TypeEditor> createState() => _TypeEditorState();
}

class _TypeEditorState extends ConsumerState<_TypeEditor> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _description = TextEditingController(text: widget.existing?.description ?? '');
  late String _category = widget.existing?.category ?? 'organisation';
  late bool _active = widget.existing?.isActive ?? true;

  /// identifier type id → required?
  late final Map<int, bool> _identifiers = {for (final i in widget.existing?.identifiers ?? const []) i.identifierTypeId: i.required};

  /// One checklist per client: the checklist a client of this type gets.
  late int? _checklist = widget.existing?.checklists.firstOrNull?.checklistTypeId;
  bool _applyToExisting = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return setState(() => _error = 'A name is required');
    setState(() => _saving = true);
    try {
      await ref.read(clientsApiProvider).saveClientType(widget.existing?.id, {
        'name': _name.text.trim(),
        'category': _category,
        'description': _description.text.trim(),
        'isActive': _active,
        'identifiers': [
          for (final e in _identifiers.entries) {'identifierTypeId': e.key, 'isRequired': e.value},
        ],
        'checklistTypeIds': [?_checklist],
        'applyToExisting': _applyToExisting,
      });
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() {
        _saving = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final applicable = widget.config.identifierTypes.where((t) => t.appliesToCategory(_category) || _identifiers.containsKey(t.id)).toList();
    final checklistTypes = ref.watch(checklistTypesProvider).valueOrNull ?? const <ChecklistType>[];
    return AlertDialog(
      title: Text(widget.existing == null ? 'New client type' : 'Edit ${widget.existing!.name}'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Name *', hintText: 'e.g. Church, Agent, Cooperative'),
              ),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'individual', label: Text('Individual'), icon: Icon(Icons.person_outline, size: 16)),
                  ButtonSegment(value: 'organisation', label: Text('Organisation'), icon: Icon(Icons.business_outlined, size: 16)),
                ],
                selected: {_category},
                onSelectionChanged: (s) => setState(() => _category = s.first),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _description,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _active,
                onChanged: (v) => setState(() => _active = v),
                title: const Text('Available for new clients'),
              ),
              const SizedBox(height: 6),
              Text('IDENTIFIERS THIS TYPE ASKS FOR', style: Theme.of(context).textTheme.labelSmall),
              for (final t in applicable)
                Row(
                  children: [
                    Checkbox(
                      value: _identifiers.containsKey(t.id),
                      onChanged: (v) => setState(() => v == true ? _identifiers[t.id] = false : _identifiers.remove(t.id)),
                    ),
                    Expanded(
                      child: Text(t.name, style: TextStyle(color: t.isActive ? null : tokens.ink3)),
                    ),
                    if (_identifiers.containsKey(t.id))
                      FilterChip(label: const Text('Required'), selected: _identifiers[t.id]!, onSelected: (v) => setState(() => _identifiers[t.id] = v)),
                  ],
                ),
              const SizedBox(height: 12),
              Text('CHECKLIST EVERY CLIENT OF THIS TYPE GETS', style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 6),
              if (checklistTypes.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text('No checklist types yet — add them on the Checklist types tab.', style: TextStyle(fontSize: 12, color: tokens.ink3)),
                )
              else
                DropdownButtonFormField<int?>(
                  initialValue: checklistTypes.any((c) => c.id == _checklist) ? _checklist : null,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Checklist',
                    helperText: 'Created with the client and shown on the client panel, ready for documents.',
                  ),
                  items: [
                    const DropdownMenuItem<int?>(value: null, child: Text('— No checklist —')),
                    for (final c in checklistTypes.where((c) => c.isActive || c.id == _checklist))
                      DropdownMenuItem<int?>(
                        value: c.id,
                        child: Text('${c.name} · ${c.itemCount} documents, ${c.mandatoryCount} mandatory', overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => setState(() => _checklist = v),
                ),
              if (widget.existing != null && widget.existing!.clientCount > 0)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _applyToExisting,
                  onChanged: (v) => setState(() => _applyToExisting = v),
                  title: Text('Also give it to the ${widget.existing!.clientCount} existing client(s) of this type'),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_error!, style: TextStyle(color: tokens.bad)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving…' : 'Save')),
      ],
    );
  }
}

const _uniquenessLabels = {
  'block': ('Must be unique', 'A second client with the same value is refused'),
  'warn': ('Warn on duplicates', 'Saved, but both clients are flagged'),
  'none': ('No check', 'Several clients may share it'),
};

class _IdentifiersTab extends ConsumerWidget {
  const _IdentifiersTab({required this.config});

  final ClientConfig config;

  Future<void> _edit(BuildContext context, WidgetRef ref, IdentifierTypeDef? t) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _IdentifierEditor(existing: t),
    );
    if (saved == true) ref.invalidate(clientConfigProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton.icon(onPressed: () => _edit(context, ref, null), icon: const Icon(Icons.add, size: 16), label: const Text('New identifier')),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.separated(
            itemCount: config.identifierTypes.length,
            separatorBuilder: (_, _) => Divider(height: 1, color: tokens.line),
            itemBuilder: (context, i) {
              final t = config.identifierTypes[i];
              final color = switch (t.uniqueness) {
                'block' => tokens.bad,
                'warn' => tokens.warn,
                _ => tokens.ink3,
              };
              return ListTile(
                leading: Icon(t.uniqueness == 'block' ? Icons.fingerprint : Icons.badge_outlined, color: t.isActive ? tokens.accD : tokens.ink3),
                title: Row(
                  children: [
                    Text(
                      t.name,
                      style: TextStyle(fontWeight: FontWeight.w600, color: t.isActive ? null : tokens.ink3),
                    ),
                    const SizedBox(width: 8),
                    TagChip(_uniquenessLabels[t.uniqueness]?.$1 ?? t.uniqueness, color: color),
                    if (!t.isActive) ...[const SizedBox(width: 6), TagChip('Off', color: tokens.ink3)],
                  ],
                ),
                subtitle: Text(
                  [
                    switch (t.appliesTo) {
                      'individual' => 'Individuals',
                      'organisation' => 'Organisations',
                      _ => 'Individuals and organisations',
                    },
                    if (t.kind != 'text') t.kind,
                    if (t.pattern != null) 'format: ${t.pattern}',
                  ].join(' · '),
                  style: TextStyle(fontSize: 11.5, color: tokens.ink2),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${t.valueCount} values', style: TextStyle(fontSize: 11.5, color: tokens.ink3)),
                    IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _edit(context, ref, t)),
                    IconButton(
                      tooltip: 'Delete',
                      icon: Icon(Icons.delete_outline, size: 18, color: tokens.bad),
                      onPressed: () async {
                        final ok = await ConfirmDialog.show(context, title: 'Delete "${t.name}"?', okLabel: 'Delete', danger: true);
                        if (ok == null) return;
                        try {
                          await ref.read(clientsApiProvider).deleteIdentifierType(t.id);
                          ref.invalidate(clientConfigProvider);
                        } on ApiException catch (e) {
                          if (context.mounted) await ResultDialog.showError(context, e.message);
                        }
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _IdentifierEditor extends ConsumerStatefulWidget {
  const _IdentifierEditor({this.existing});

  final IdentifierTypeDef? existing;

  @override
  ConsumerState<_IdentifierEditor> createState() => _IdentifierEditorState();
}

class _IdentifierEditorState extends ConsumerState<_IdentifierEditor> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _pattern = TextEditingController(text: widget.existing?.pattern ?? '');
  late final _hint = TextEditingController(text: widget.existing?.hint ?? '');
  late String _appliesTo = widget.existing?.appliesTo ?? 'both';
  late String _kind = widget.existing?.kind ?? 'text';
  late String _uniqueness = widget.existing?.uniqueness ?? 'block';
  late bool _active = widget.existing?.isActive ?? true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _pattern.dispose();
    _hint.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return setState(() => _error = 'A name is required');
    final pattern = _pattern.text.trim();
    if (pattern.isNotEmpty) {
      try {
        RegExp(pattern);
      } on FormatException {
        return setState(() => _error = 'The format check is not a valid regular expression');
      }
    }
    setState(() => _saving = true);
    try {
      await ref.read(clientsApiProvider).saveIdentifierType(widget.existing?.id, {
        'name': _name.text.trim(),
        'appliesTo': _appliesTo,
        'kind': _kind,
        'uniqueness': _uniqueness,
        'pattern': pattern,
        'hint': _hint.text.trim(),
        'isActive': _active,
      });
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() {
        _saving = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AlertDialog(
      title: Text(widget.existing == null ? 'New identifier' : 'Edit ${widget.existing!.name}'),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Name *', hintText: 'e.g. Voter card no., NUIT, Church registration no.'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _appliesTo,
                decoration: const InputDecoration(labelText: 'For'),
                items: const [
                  DropdownMenuItem(value: 'both', child: Text('Individuals and organisations')),
                  DropdownMenuItem(value: 'individual', child: Text('Individuals')),
                  DropdownMenuItem(value: 'organisation', child: Text('Organisations')),
                ],
                onChanged: (v) => setState(() => _appliesTo = v ?? _appliesTo),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _kind,
                decoration: const InputDecoration(labelText: 'Kind of value', helperText: 'Phone numbers and emails are compared in their own way'),
                items: const [
                  DropdownMenuItem(value: 'text', child: Text('Number / text')),
                  DropdownMenuItem(value: 'phone', child: Text('Phone number')),
                  DropdownMenuItem(value: 'email', child: Text('Email address')),
                ],
                onChanged: (v) => setState(() => _kind = v ?? _kind),
              ),
              const SizedBox(height: 10),
              Text('WHEN ANOTHER CLIENT HAS THE SAME VALUE', style: Theme.of(context).textTheme.labelSmall),
              RadioGroup<String>(
                groupValue: _uniqueness,
                onChanged: (v) => setState(() => _uniqueness = v ?? _uniqueness),
                child: Column(
                  children: [
                    for (final e in _uniquenessLabels.entries)
                      RadioListTile<String>(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: e.key,
                        title: Text(e.value.$1),
                        subtitle: Text(e.value.$2, style: TextStyle(fontSize: 11.5, color: tokens.ink2)),
                      ),
                  ],
                ),
              ),
              TextField(
                controller: _pattern,
                decoration: const InputDecoration(
                  labelText: 'Format check (optional)',
                  helperText: r'A regular expression, e.g. ^\d{12}[A-Z]$',
                  helperMaxLines: 2,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _hint,
                decoration: const InputDecoration(labelText: 'Hint shown under the field'),
              ),
              SwitchListTile(contentPadding: EdgeInsets.zero, value: _active, onChanged: (v) => setState(() => _active = v), title: const Text('In use')),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_error!, style: TextStyle(color: tokens.bad)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving…' : 'Save')),
      ],
    );
  }
}
