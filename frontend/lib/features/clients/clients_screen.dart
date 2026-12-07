import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/access/access.dart';
import '../../core/api/api_exception.dart';
import '../../core/api/api_providers.dart';
import '../../core/models/document_record.dart';
import '../../core/router/route_paths.dart';
import '../../core/theme/pspf_tokens.dart';
import '../../core/theme/ui_config.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/document_picker_dialog.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/stat_grid.dart';
import '../../core/widgets/status_chip.dart';
import '../departments/providers/departments_providers.dart';
import '../users/providers/users_providers.dart';
import 'clients_data.dart';

final _clientQueryProvider = StateProvider.autoDispose<String>((ref) => '');
final _clientStatusProvider = StateProvider.autoDispose<String?>((ref) => null);
final _selectedClientProvider = StateProvider.autoDispose<int?>((ref) => null);

/// Every record filed under one client (newest first).
final clientDocumentsProvider = FutureProvider.autoDispose.family<List<DocumentRecord>, int>(
  (ref, clientId) => ref.watch(documentsApiProvider).search(clientId: clientId, limit: 1000),
);

String clientRepositoryLink(ClientRow c) =>
    Uri(path: RoutePaths.repository, queryParameters: {'clientId': '${c.id}', 'label': 'Client: ${c.name}'}).toString();

/// Clients (CRM): the organisations and people records are kept for. Each
/// client lists every record linked to it; records are linked from here
/// ("Link records") or from the Repository (select → "Link to client").
class ClientsScreen extends ConsumerWidget {
  const ClientsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final access = ref.watch(accessProvider);
    final clientsAsync = ref.watch(clientsListProvider);
    final query = ref.watch(_clientQueryProvider).toLowerCase();
    final status = ref.watch(_clientStatusProvider);
    final view = ref.watch(collectionViewProvider('clients'));
    final selectedId = ref.watch(_selectedClientProvider);
    final wide = MediaQuery.sizeOf(context).width >= 1180;

    final all = clientsAsync.valueOrNull ?? const <ClientRow>[];
    final visible = [
      for (final c in all)
        if ((status == null || c.status == status) &&
            (query.isEmpty ||
                c.name.toLowerCase().contains(query) ||
                (c.clientCode ?? '').toLowerCase().contains(query) ||
                (c.contactPerson ?? '').toLowerCase().contains(query) ||
                (c.industry ?? '').toLowerCase().contains(query)))
          c,
    ];
    final selected = all.where((c) => c.id == selectedId).firstOrNull;
    int count(String s) => all.where((c) => c.status == s).length;

    return Padding(
      padding: context.ui.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Clients', style: Theme.of(context).textTheme.titleLarge),
                    Text('Organisations and people you keep records for — open one to see everything filed under it', style: TextStyle(fontSize: 12, color: tokens.ink2)),
                  ],
                ),
              ),
              if (access.can('clients', 'create'))
                ElevatedButton.icon(
                  onPressed: () => showClientEditor(context, ref),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('New client'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          StatGrid(
            items: [
              StatItem(Icons.business_outlined, 'Clients', clientsAsync.hasValue ? '${all.length}' : '…', onTap: () => ref.read(_clientStatusProvider.notifier).state = null),
              StatItem(Icons.check_circle_outline, 'Active', '${count('active')}', color: tokens.ok, onTap: () => ref.read(_clientStatusProvider.notifier).state = 'active'),
              StatItem(Icons.trending_up, 'Prospects', '${count('prospect')}', color: tokens.info, onTap: () => ref.read(_clientStatusProvider.notifier).state = 'prospect'),
              StatItem(Icons.pause_circle_outline, 'Inactive', '${count('inactive')}', color: tokens.ink3, onTap: () => ref.read(_clientStatusProvider.notifier).state = 'inactive'),
              StatItem(Icons.description_outlined, 'Linked records', '${all.fold<int>(0, (s, c) => s + c.documentCount)}'),
              StatItem(Icons.person_outline, 'Individuals', '${all.where((c) => c.clientType == 'individual').length}'),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 280,
                child: TextField(
                  decoration: const InputDecoration(isDense: true, prefixIcon: Icon(Icons.search, size: 18), hintText: 'Search name, code, contact, industry'),
                  onChanged: (v) => ref.read(_clientQueryProvider.notifier).state = v,
                ),
              ),
              const SizedBox(width: 8),
              if (status != null)
                InputChip(label: Text('Status: $status'), onDeleted: () => ref.read(_clientStatusProvider.notifier).state = null),
              const Spacer(),
              const CollectionViewToggle(page: 'clients'),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: clientsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => ErrorState(message: e is ApiException ? e.message : '$e', onRetry: () => ref.invalidate(clientsListProvider)),
              data: (_) {
                if (all.isEmpty) {
                  return EmptyState(
                    message: 'No clients yet. Add one, then link records to it from here or from the Repository.',
                    action: access.can('clients', 'create')
                        ? ElevatedButton(onPressed: () => showClientEditor(context, ref), child: const Text('New client'))
                        : null,
                  );
                }
                final list = view == CollectionView.grid ? _ClientGrid(clients: visible) : _ClientTable(clients: visible);
                if (!wide || selected == null) {
                  return Stack(
                    children: [
                      Positioned.fill(child: list),
                      if (selected != null)
                        Positioned(
                          top: 0,
                          right: 0,
                          bottom: 0,
                          width: 420,
                          child: Material(elevation: 8, child: _ClientDetail(client: selected)),
                        ),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: list),
                    const SizedBox(width: 12),
                    SizedBox(width: 440, child: _ClientDetail(client: selected)),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

Color _statusColor(PspfTokens tokens, String status) => switch (status) {
  'active' => tokens.ok,
  'prospect' => tokens.info,
  _ => tokens.ink3,
};

class _ClientTable extends ConsumerWidget {
  const _ClientTable({required this.clients});

  final List<ClientRow> clients;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final selectedId = ref.watch(_selectedClientProvider);
    Widget head(String t, {int flex = 1}) => Expanded(flex: flex, child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5)));
    return Container(
      clipBehavior: context.ui.cardClip,
      decoration: BoxDecoration(borderRadius: context.ui.cardRadius, color: tokens.surf, border: context.ui.cardBorder(tokens.line)),
      child: Column(
        children: [
          Container(
            color: tokens.surf2,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(children: [head('Client', flex: 3), head('Contact', flex: 2), head('Department', flex: 2), head('Status'), head('Records')]),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: clients.length,
              itemBuilder: (context, i) {
                final c = clients[i];
                return InkWell(
                  onTap: () => ref.read(_selectedClientProvider.notifier).state = c.id == selectedId ? null : c.id,
                  onDoubleTap: () => context.go(clientRepositoryLink(c)),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: c.id == selectedId ? tokens.sel : null,
                      border: Border(top: BorderSide(color: tokens.line)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Row(
                            children: [
                              Icon(c.clientType == 'individual' ? Icons.person_outline : Icons.business_outlined, size: 16, color: tokens.accD),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5), overflow: TextOverflow.ellipsis),
                                    Text([c.clientCode, c.industry].whereType<String>().join(' · '), style: TextStyle(fontSize: 11, color: tokens.ink3), overflow: TextOverflow.ellipsis),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(flex: 2, child: Text(c.contactPerson ?? c.email ?? '—', style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis)),
                        Expanded(flex: 2, child: Text(c.departmentName ?? '—', style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis)),
                        Expanded(child: Align(alignment: Alignment.centerLeft, child: TagChip(c.status, color: _statusColor(tokens, c.status)))),
                        Expanded(child: Text('${c.documentCount}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ClientGrid extends ConsumerWidget {
  const _ClientGrid({required this.clients});

  final List<ClientRow> clients;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    return EntityGrid(
      tileHeight: 158,
      children: [
        for (final c in clients)
          EntityCard(
            onTap: () => ref.read(_selectedClientProvider.notifier).state = c.id,
            leading: CircleAvatar(
              radius: 16,
              backgroundColor: tokens.acc.withValues(alpha: 0.15),
              child: Text(c.name.isEmpty ? '?' : c.name[0].toUpperCase(), style: TextStyle(color: tokens.accD, fontWeight: FontWeight.w700)),
            ),
            title: c.name,
            subtitle: [c.clientCode, c.industry].whereType<String>().join(' · '),
            accent: _statusColor(tokens, c.status),
            badges: [TagChip(c.status, color: _statusColor(tokens, c.status)), TagChip('${c.documentCount} records', icon: Icons.description_outlined)],
            facts: [('Contact', c.contactPerson ?? c.email ?? '—'), ('Department', c.departmentName ?? '—')],
          ),
      ],
    );
  }
}

class _ClientDetail extends ConsumerWidget {
  const _ClientDetail({required this.client});

  final ClientRow client;

  Future<void> _linkRecords(BuildContext context, WidgetRef ref) async {
    final doc = await showDialog<DocumentRecord>(context: context, builder: (_) => DocumentPickerDialog(title: 'Link a record to ${client.name}'));
    if (doc == null) return;
    try {
      final r = await ref.read(documentsApiProvider).bulkLink([doc.id], clientId: client.id);
      ref.invalidate(clientDocumentsProvider(client.id));
      ref.invalidate(clientsListProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(r.updated == 1 ? '${doc.recordNo} linked to ${client.name}.' : 'Not linked — you need edit access to ${doc.recordNo}.')),
        );
      }
    } on ApiException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _unlink(BuildContext context, WidgetRef ref, DocumentRecord d) async {
    try {
      await ref.read(documentsApiProvider).bulkLink([d.id], clearClient: true);
      ref.invalidate(clientDocumentsProvider(client.id));
      ref.invalidate(clientsListProvider);
    } on ApiException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Delete ${client.name}?',
      body: 'Its ${client.documentCount} linked record(s) are kept — they are only unlinked from this client.',
      okLabel: 'Delete client',
      danger: true,
    );
    if (ok == null) return;
    try {
      await ref.read(clientsApiProvider).delete(client.id);
      ref.read(_selectedClientProvider.notifier).state = null;
      ref.invalidate(clientsListProvider);
    } on ApiException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final access = ref.watch(accessProvider);
    final docsAsync = ref.watch(clientDocumentsProvider(client.id));
    Widget fact(IconData icon, String? value) => value == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                Icon(icon, size: 14, color: tokens.ink3),
                const SizedBox(width: 6),
                Expanded(child: SelectableText(value, style: const TextStyle(fontSize: 12))),
              ],
            ),
          );

    return Container(
      decoration: BoxDecoration(color: tokens.surf, borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: _statusColor(tokens, client.status), width: 3))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(client.name, style: Theme.of(context).textTheme.titleMedium)),
                    IconButton(tooltip: 'Close', icon: const Icon(Icons.close, size: 18), onPressed: () => ref.read(_selectedClientProvider.notifier).state = null),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    TagChip(client.status, color: _statusColor(tokens, client.status)),
                    TagChip(client.clientType),
                    if (client.clientCode != null) TagChip(client.clientCode!, icon: Icons.tag),
                    if (client.industry != null) TagChip(client.industry!),
                  ],
                ),
                const SizedBox(height: 6),
                fact(Icons.person_outline, client.contactPerson),
                fact(Icons.mail_outline, client.email),
                fact(Icons.phone_outlined, client.phone),
                fact(Icons.place_outlined, client.address),
                fact(Icons.apartment_outlined, client.departmentName == null ? null : 'Department: ${client.departmentName}'),
                fact(Icons.support_agent_outlined, client.accountManagerName == null ? null : 'Account manager: ${client.accountManagerName}'),
                if (client.notes != null) fact(Icons.notes_outlined, client.notes),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => context.go(clientRepositoryLink(client)),
                      icon: const Icon(Icons.folder_open_outlined, size: 16),
                      label: const Text('Open in Repository'),
                    ),
                    OutlinedButton.icon(onPressed: () => _linkRecords(context, ref), icon: const Icon(Icons.link, size: 16), label: const Text('Link record')),
                    if (access.can('clients', 'edit'))
                      OutlinedButton.icon(
                        onPressed: () => showClientEditor(context, ref, existing: client),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Edit'),
                      ),
                    if (access.can('clients', 'delete'))
                      OutlinedButton.icon(
                        onPressed: () => _delete(context, ref),
                        style: OutlinedButton.styleFrom(foregroundColor: tokens.bad),
                        icon: const Icon(Icons.delete_outline, size: 16),
                        label: const Text('Delete'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            color: tokens.surf2,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Text('LINKED RECORDS (${docsAsync.valueOrNull?.length ?? client.documentCount})', style: Theme.of(context).textTheme.labelSmall),
          ),
          Expanded(
            child: docsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(e is ApiException ? e.message : '$e')),
              data: (docs) => docs.isEmpty
                  ? const EmptyState(message: 'No records linked yet.')
                  : ListView.separated(
                      itemCount: docs.length,
                      separatorBuilder: (_, _) => Divider(height: 1, color: tokens.line),
                      itemBuilder: (context, i) {
                        final d = docs[i];
                        return ListTile(
                          dense: true,
                          leading: Icon(Icons.description_outlined, size: 18, color: tokens.accD),
                          title: Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${d.recordNo} · ${d.documentType ?? ''} · ${d.department ?? 'no department'}', maxLines: 1, overflow: TextOverflow.ellipsis),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              StatusChip.forDocumentStatus(d.status),
                              IconButton(tooltip: 'Unlink', icon: const Icon(Icons.link_off, size: 16), onPressed: () => _unlink(context, ref, d)),
                            ],
                          ),
                          onTap: () => context.go(RoutePaths.viewerFor('${d.id}')),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Create or edit a client.
Future<void> showClientEditor(BuildContext context, WidgetRef ref, {ClientRow? existing}) async {
  final saved = await showDialog<bool>(context: context, builder: (_) => _ClientEditor(existing: existing));
  if (saved == true) ref.invalidate(clientsListProvider);
}

class _ClientEditor extends ConsumerStatefulWidget {
  const _ClientEditor({this.existing});

  final ClientRow? existing;

  @override
  ConsumerState<_ClientEditor> createState() => _ClientEditorState();
}

class _ClientEditorState extends ConsumerState<_ClientEditor> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _code = TextEditingController(text: widget.existing?.clientCode ?? '');
  late final _contact = TextEditingController(text: widget.existing?.contactPerson ?? '');
  late final _email = TextEditingController(text: widget.existing?.email ?? '');
  late final _phone = TextEditingController(text: widget.existing?.phone ?? '');
  late final _address = TextEditingController(text: widget.existing?.address ?? '');
  late final _industry = TextEditingController(text: widget.existing?.industry ?? '');
  late final _notes = TextEditingController(text: widget.existing?.notes ?? '');
  late String _type = widget.existing?.clientType ?? 'organisation';
  late String _status = widget.existing?.status ?? 'active';
  late int? _departmentId = widget.existing?.departmentId;
  late int? _managerId = widget.existing?.accountManagerId;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _code, _contact, _email, _phone, _address, _industry, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Name is required');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final fields = <String, dynamic>{
      'name': _name.text.trim(),
      'clientCode': _code.text.trim(),
      'clientType': _type,
      'status': _status,
      'contactPerson': _contact.text.trim(),
      'email': _email.text.trim(),
      'phone': _phone.text.trim(),
      'address': _address.text.trim(),
      'industry': _industry.text.trim(),
      'notes': _notes.text.trim(),
      'departmentId': _departmentId,
      'accountManagerId': _managerId,
    };
    try {
      final api = ref.read(clientsApiProvider);
      if (widget.existing == null) {
        await api.create(fields);
      } else {
        await api.update(widget.existing!.id, fields);
      }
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
    final departments = ref.watch(departmentsListProvider).valueOrNull ?? const [];
    final users = ref.watch(usersListProvider).valueOrNull ?? const [];
    Widget field(TextEditingController c, String label, {int lines = 1}) => TextField(
      controller: c,
      maxLines: lines,
      decoration: InputDecoration(labelText: label, isDense: true),
    );
    Widget pair(Widget a, Widget b) => Row(children: [Expanded(child: a), const SizedBox(width: 10), Expanded(child: b)]);

    return AlertDialog(
      title: Text(widget.existing == null ? 'New client' : 'Edit ${widget.existing!.name}'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              pair(field(_name, 'Name *'), field(_code, 'Client code')),
              const SizedBox(height: 10),
              pair(
                DropdownButtonFormField<String>(
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'Type', isDense: true),
                  items: const [
                    DropdownMenuItem(value: 'organisation', child: Text('Organisation')),
                    DropdownMenuItem(value: 'individual', child: Text('Individual')),
                  ],
                  onChanged: (v) => setState(() => _type = v ?? _type),
                ),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Status', isDense: true),
                  items: const [
                    DropdownMenuItem(value: 'active', child: Text('Active')),
                    DropdownMenuItem(value: 'prospect', child: Text('Prospect')),
                    DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                  ],
                  onChanged: (v) => setState(() => _status = v ?? _status),
                ),
              ),
              const SizedBox(height: 10),
              pair(field(_contact, 'Contact person'), field(_industry, 'Industry')),
              const SizedBox(height: 10),
              pair(field(_email, 'Email'), field(_phone, 'Phone')),
              const SizedBox(height: 10),
              field(_address, 'Address'),
              const SizedBox(height: 10),
              pair(
                DropdownButtonFormField<int?>(
                  initialValue: _departmentId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Owning department', isDense: true),
                  items: [const DropdownMenuItem(value: null, child: Text('—')), for (final d in departments) DropdownMenuItem(value: d.id, child: Text(d.name))],
                  onChanged: (v) => setState(() => _departmentId = v),
                ),
                DropdownButtonFormField<int?>(
                  initialValue: _managerId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Account manager', isDense: true),
                  items: [const DropdownMenuItem(value: null, child: Text('—')), for (final u in users) DropdownMenuItem(value: u.id, child: Text(u.fullName))],
                  onChanged: (v) => setState(() => _managerId = v),
                ),
              ),
              const SizedBox(height: 10),
              field(_notes, 'Notes', lines: 3),
              if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: TextStyle(color: context.tokens.bad))),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        ElevatedButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving…' : 'Save')),
      ],
    );
  }
}
