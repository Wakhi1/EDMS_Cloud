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
import 'checklists/checklist_data.dart';
import 'checklists/client_checklist_screen.dart' show clientChecklistPath;
import 'checklists/client_checklist_steps.dart';
import 'client_profile.dart';
import 'clients_data.dart';

final _clientQueryProvider = StateProvider.autoDispose<String>((ref) => '');
final _clientStatusProvider = StateProvider.autoDispose<String?>((ref) => null);
final _clientKycProvider = StateProvider.autoDispose<String?>((ref) => null);
final _clientFlaggedProvider = StateProvider.autoDispose<bool>((ref) => false);
final _selectedClientProvider = StateProvider.autoDispose<int?>((ref) => null);

/// Every record filed under one client (newest first).
final clientDocumentsProvider = FutureProvider.autoDispose.family<List<DocumentRecord>, int>(
  (ref, clientId) => ref.watch(documentsApiProvider).search(clientId: clientId, limit: 1000),
);

String clientRepositoryLink(ClientRow c) => Uri(path: RoutePaths.repository, queryParameters: {'clientId': '${c.id}', 'label': 'Client: ${c.name}'}).toString();

const _kycLabels = {'complete': 'KYC complete', 'in_progress': 'KYC in progress', 'not_started': 'KYC not started', 'none': 'No checklist'};

Color _kycColor(PspfTokens tokens, String state) => switch (state) {
  'complete' => tokens.ok,
  'in_progress' => tokens.warn,
  'not_started' => tokens.bad,
  _ => tokens.ink3,
};

String _shortDate(String? iso) {
  final d = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
  if (d == null) return '—';
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${d.day} ${m[d.month - 1]} ${d.year}';
}

/// Clients (CRM): the organisations and people records are kept for. Each
/// client lists every record linked to it and the progress of its KYC
/// checklists; records are linked from here or from the Repository.
class ClientsScreen extends ConsumerWidget {
  const ClientsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final access = ref.watch(accessProvider);
    final clientsAsync = ref.watch(clientsListProvider);
    final query = ref.watch(_clientQueryProvider).toLowerCase();
    final status = ref.watch(_clientStatusProvider);
    final kyc = ref.watch(_clientKycProvider);
    final flagged = ref.watch(_clientFlaggedProvider);
    final view = ref.watch(collectionViewProvider('clients'));
    final selectedId = ref.watch(_selectedClientProvider);
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 1280;
    final narrow = width < 700;

    final all = clientsAsync.valueOrNull ?? const <ClientRow>[];
    final visible = [
      for (final c in all)
        if ((status == null || c.status == status) &&
            (kyc == null || c.kycState == kyc) &&
            (!flagged || c.sharedIdentifierCount > 0) &&
            (query.isEmpty ||
                c.name.toLowerCase().contains(query) ||
                (c.clientCode ?? '').toLowerCase().contains(query) ||
                (c.contactPerson ?? '').toLowerCase().contains(query) ||
                (c.email ?? '').toLowerCase().contains(query) ||
                (c.phone ?? '').toLowerCase().contains(query) ||
                (c.industry ?? '').toLowerCase().contains(query) ||
                (c.clientTypeName ?? '').toLowerCase().contains(query)))
          c,
    ];
    final selected = all.where((c) => c.id == selectedId).firstOrNull;
    int count(String s) => all.where((c) => c.status == s).length;
    int kycCount(String s) => all.where((c) => c.kycState == s).length;
    void setKyc(String? s) => ref.read(_clientKycProvider.notifier).state = s;

    final newButton = access.can('clients', 'create')
        ? ElevatedButton.icon(onPressed: () => showClientEditor(context, ref), icon: const Icon(Icons.add, size: 16), label: const Text('New client'))
        : null;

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
                    if (!narrow)
                      Text(
                        'Organisations and people you keep records for, with their KYC progress — open one to see everything filed under it',
                        style: TextStyle(fontSize: 12, color: tokens.ink2),
                      ),
                  ],
                ),
              ),
              ?newButton,
            ],
          ),
          const SizedBox(height: 12),
          StatGrid(
            items: [
              StatItem(
                Icons.business_outlined,
                'Clients',
                clientsAsync.hasValue ? '${all.length}' : '…',
                onTap: () {
                  ref.read(_clientStatusProvider.notifier).state = null;
                  setKyc(null);
                  ref.read(_clientFlaggedProvider.notifier).state = false;
                },
              ),
              StatItem(
                Icons.check_circle_outline,
                'Active',
                '${count('active')}',
                color: tokens.ok,
                onTap: () => ref.read(_clientStatusProvider.notifier).state = 'active',
              ),
              StatItem(
                Icons.trending_up,
                'Prospects',
                '${count('prospect')}',
                color: tokens.info,
                onTap: () => ref.read(_clientStatusProvider.notifier).state = 'prospect',
              ),
              StatItem(Icons.verified_outlined, 'KYC complete', '${kycCount('complete')}', color: tokens.ok, onTap: () => setKyc('complete')),
              StatItem(
                Icons.hourglass_bottom,
                'KYC outstanding',
                '${kycCount('in_progress') + kycCount('not_started')}',
                color: tokens.warn,
                tooltip: 'Clients still missing mandatory documents',
                onTap: () => setKyc('in_progress'),
              ),
              StatItem(Icons.description_outlined, 'Linked records', '${all.fold<int>(0, (s, c) => s + c.documentCount)}'),
              StatItem(
                Icons.flag_outlined,
                'Possible duplicates',
                '${all.where((c) => c.sharedIdentifierCount > 0).length}',
                color: all.any((c) => c.sharedIdentifierCount > 0) ? tokens.bad : tokens.ink3,
                tooltip: 'Clients sharing an identifier (ID, registration no., phone, …) with another client',
                onTap: () => ref.read(_clientFlaggedProvider.notifier).state = true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: narrow ? width - 40 : 300,
                child: TextField(
                  decoration: const InputDecoration(
                    isDense: true,
                    prefixIcon: Icon(Icons.search, size: 18),
                    hintText: 'Search name, code, contact, phone, type',
                  ),
                  onChanged: (v) => ref.read(_clientQueryProvider.notifier).state = v,
                ),
              ),
              _FilterMenu(
                label: 'Status',
                value: status,
                options: const {'active': 'Active', 'prospect': 'Prospect', 'inactive': 'Inactive'},
                onChanged: (v) => ref.read(_clientStatusProvider.notifier).state = v,
              ),
              _FilterMenu(label: 'KYC', value: kyc, options: _kycLabels, onChanged: setKyc),
              if (flagged)
                InputChip(
                  avatar: Icon(Icons.flag, size: 15, color: tokens.bad),
                  label: const Text('Possible duplicates'),
                  onDeleted: () => ref.read(_clientFlaggedProvider.notifier).state = false,
                ),
              Text('${visible.length} of ${all.length}', style: TextStyle(fontSize: 12, color: tokens.ink3)),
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
                    message: 'No clients yet. Add one — it starts with the KYC checklist of its client type.',
                    action: access.can('clients', 'create')
                        ? ElevatedButton(onPressed: () => showClientEditor(context, ref), child: const Text('New client'))
                        : null,
                  );
                }
                if (visible.isEmpty) return const EmptyState(message: 'No clients match these filters.');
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
                          // Narrow: the whole content width; otherwise a 460px drawer.
                          left: width < 560 ? 0 : null,
                          width: width < 560 ? null : 460,
                          child: Material(
                            elevation: 8,
                            borderRadius: context.ui.cardRadius,
                            child: _ClientDetail(client: selected),
                          ),
                        ),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: list),
                    const SizedBox(width: 12),
                    SizedBox(width: 460, child: _ClientDetail(client: selected)),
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

/// A compact "Label: value ▾" filter button.
class _FilterMenu extends StatelessWidget {
  const _FilterMenu({required this.label, required this.value, required this.options, required this.onChanged});

  final String label;
  final String? value;
  final Map<String, String> options;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return PopupMenuButton<String>(
      tooltip: 'Filter by $label',
      onSelected: (v) => onChanged(v.isEmpty ? null : v),
      itemBuilder: (_) => [
        PopupMenuItem(value: '', child: Text('Any $label'.toLowerCase().replaceFirst('any', 'Any'))),
        for (final e in options.entries) CheckedPopupMenuItem(value: e.key, checked: value == e.key, child: Text(e.value)),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: value == null ? tokens.surf : tokens.sel,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: value == null ? tokens.line : tokens.acc),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value == null ? label : '$label: ${options[value] ?? value}',
              style: TextStyle(fontSize: 12.5, color: value == null ? tokens.ink2 : tokens.accD),
            ),
            const SizedBox(width: 4),
            Icon(Icons.arrow_drop_down, size: 18, color: tokens.ink3),
          ],
        ),
      ),
    );
  }
}

Color _statusColor(PspfTokens tokens, String status) => switch (status) {
  'active' => tokens.ok,
  'prospect' => tokens.info,
  _ => tokens.ink3,
};

/// Mandatory-document progress: a bar, "7/10" and the state.
class KycProgress extends StatelessWidget {
  const KycProgress({super.key, required this.client, this.showLabel = true});

  final ClientRow client;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final state = client.kycState;
    final color = _kycColor(tokens, state);
    if (state == 'none') return Text('No checklist', style: TextStyle(fontSize: 11.5, color: tokens.ink3));
    return Tooltip(
      message:
          '${client.checklistMandatoryAvailable} of ${client.checklistMandatory} mandatory · '
          '${client.checklistAvailable} of ${client.checklistItems} documents in all',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(value: client.kycProgress, minHeight: 6, color: color, backgroundColor: tokens.line),
                ),
              ),
              const SizedBox(width: 6),
              Text('${client.checklistMandatoryAvailable}/${client.checklistMandatory}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
            ],
          ),
          if (showLabel) ...[
            const SizedBox(height: 2),
            Text(
              _kycLabels[state]!,
              style: TextStyle(fontSize: 10.5, color: color, fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }
}

class _ClientTable extends ConsumerWidget {
  const _ClientTable({required this.clients});

  final List<ClientRow> clients;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final selectedId = ref.watch(_selectedClientProvider);
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final showContact = w >= 900;
        final showActivity = w >= 1080;
        final showRecords = w >= 620;
        final showType = w >= 760;
        Widget head(String t, {int flex = 1, TextAlign align = TextAlign.left}) => Expanded(
          flex: flex,
          child: Text(
            t.toUpperCase(),
            textAlign: align,
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 10.5, letterSpacing: 0.4, color: tokens.ink2),
          ),
        );
        return Container(
          clipBehavior: context.ui.cardClip,
          decoration: BoxDecoration(borderRadius: context.ui.cardRadius, color: tokens.surf, border: context.ui.cardBorder(tokens.line)),
          child: Column(
            children: [
              Container(
                color: tokens.surf2,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    head('Client', flex: 4),
                    if (showType) head('Type', flex: 2),
                    head('KYC documents', flex: 3),
                    head('Status', flex: 2),
                    if (showContact) head('Contact', flex: 3),
                    if (showRecords) head('Records', align: TextAlign.right),
                    if (showActivity) head('Last activity', flex: 2, align: TextAlign.right),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: clients.length,
                  itemBuilder: (context, i) {
                    final c = clients[i];
                    final sel = c.id == selectedId;
                    return InkWell(
                      onTap: () => ref.read(_selectedClientProvider.notifier).state = sel ? null : c.id,
                      onDoubleTap: () => context.go(clientRepositoryLink(c)),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: sel ? tokens.sel : (i.isOdd ? tokens.surf2.withValues(alpha: 0.35) : null),
                          border: Border(
                            top: BorderSide(color: tokens.line),
                            left: BorderSide(color: sel ? tokens.acc : Colors.transparent, width: 3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 15,
                                    backgroundColor: tokens.acc.withValues(alpha: 0.12),
                                    child: Icon(c.clientType == 'individual' ? Icons.person_outline : Icons.business_outlined, size: 16, color: tokens.accD),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                c.name,
                                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (c.sharedIdentifierCount > 0) ...[
                                              const SizedBox(width: 4),
                                              Tooltip(
                                                message: 'Shares ${c.sharedIdentifierCount} identifier(s) with another client',
                                                child: Icon(Icons.flag, size: 14, color: tokens.bad),
                                              ),
                                            ],
                                          ],
                                        ),
                                        Text(
                                          [c.clientCode, if (!showType) c.clientTypeName].whereType<String>().join(' · ').ifEmpty('—'),
                                          style: TextStyle(fontSize: 11, color: tokens.ink3),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (showType)
                              Expanded(
                                flex: 2,
                                child: Text(c.clientTypeName ?? '—', style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis),
                              ),
                            Expanded(
                              flex: 3,
                              child: Padding(
                                padding: const EdgeInsets.only(right: 16),
                                child: KycProgress(client: c),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: TagChip(c.status, color: _statusColor(tokens, c.status)),
                              ),
                            ),
                            if (showContact)
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(c.contactPerson ?? c.email ?? '—', style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis),
                                    if (c.phone != null)
                                      Text(
                                        c.phone!,
                                        style: TextStyle(fontSize: 11, color: tokens.ink3),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                  ],
                                ),
                              ),
                            if (showRecords)
                              Expanded(
                                child: Text(
                                  '${c.documentCount}',
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                ),
                              ),
                            if (showActivity)
                              Expanded(
                                flex: 2,
                                child: Text(
                                  _shortDate(c.lastActivityAt ?? c.createdAt),
                                  textAlign: TextAlign.right,
                                  style: TextStyle(fontSize: 12, color: tokens.ink2),
                                ),
                              ),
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
      },
    );
  }
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}

class _ClientGrid extends ConsumerWidget {
  const _ClientGrid({required this.clients});

  final List<ClientRow> clients;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    return EntityGrid(
      tileHeight: 178,
      children: [
        for (final c in clients)
          EntityCard(
            onTap: () => ref.read(_selectedClientProvider.notifier).state = c.id,
            leading: CircleAvatar(
              radius: 16,
              backgroundColor: tokens.acc.withValues(alpha: 0.15),
              child: Text(
                c.name.isEmpty ? '?' : c.name[0].toUpperCase(),
                style: TextStyle(color: tokens.accD, fontWeight: FontWeight.w700),
              ),
            ),
            title: c.name,
            subtitle: [c.clientCode, c.clientTypeName].whereType<String>().join(' · '),
            accent: _kycColor(tokens, c.kycState),
            badges: [
              TagChip(c.status, color: _statusColor(tokens, c.status)),
              TagChip(_kycLabels[c.kycState]!, color: _kycColor(tokens, c.kycState)),
              TagChip('${c.documentCount} records', icon: Icons.description_outlined),
              if (c.sharedIdentifierCount > 0) TagChip('Possible duplicate', color: tokens.bad, icon: Icons.flag),
            ],
            facts: [
              ('KYC', c.kycState == 'none' ? '—' : '${c.checklistMandatoryAvailable}/${c.checklistMandatory} mandatory'),
              ('Contact', c.contactPerson ?? c.email ?? '—'),
            ],
          ),
      ],
    );
  }
}

class _ClientDetail extends ConsumerWidget {
  const _ClientDetail({required this.client});

  final ClientRow client;

  Future<void> _linkRecords(BuildContext context, WidgetRef ref) async {
    final doc = await showDialog<DocumentRecord>(
      context: context,
      builder: (_) => DocumentPickerDialog(title: 'Link a record to ${client.name}'),
    );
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
    final docs = docsAsync.valueOrNull;
    Widget section(String title) => Container(
      color: tokens.surf2,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      child: Text(title, style: Theme.of(context).textTheme.labelSmall),
    );
    // One scrolling column: the checklist sits right under the summary so
    // documents can be dropped onto it, with details and records below.
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: tokens.surf, borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line)),
      child: Scrollbar(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 2),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: _statusColor(tokens, client.status), width: 3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(client.name, style: Theme.of(context).textTheme.titleMedium)),
                      IconButton(
                        tooltip: 'Close',
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => ref.read(_selectedClientProvider.notifier).state = null,
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      TagChip(client.status, color: _statusColor(tokens, client.status)),
                      TagChip(client.clientTypeName ?? client.clientType),
                      if (client.sharedIdentifierCount > 0) TagChip('Possible duplicate', color: tokens.bad, icon: Icons.flag),
                      if (client.clientCode != null) TagChip(client.clientCode!, icon: Icons.tag),
                      if (client.industry != null) TagChip(client.industry!),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (client.kycState != 'none') ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _kycColor(tokens, client.kycState).withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: _kycColor(tokens, client.kycState).withValues(alpha: 0.35)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(client.kycState == 'complete' ? Icons.verified : Icons.pending_actions, size: 16, color: _kycColor(tokens, client.kycState)),
                              const SizedBox(width: 6),
                              Text(
                                _kycLabels[client.kycState]!,
                                style: TextStyle(fontWeight: FontWeight.w700, color: _kycColor(tokens, client.kycState)),
                              ),
                              const Spacer(),
                              Text('${(client.kycProgress * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w700)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          KycProgress(client: client, showLabel: false),
                          const SizedBox(height: 4),
                          Text(
                            '${client.checklistMandatory - client.checklistMandatoryAvailable} mandatory document(s) outstanding · '
                            '${client.checklistAvailable} of ${client.checklistItems} received in all',
                            style: TextStyle(fontSize: 11.5, color: tokens.ink2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
            ClientChecklistSteps(client: client),
            _OtherChecklists(client: client),
            section('DETAILS'),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DetailsGrid(
                    rows: [
                      ('Client type', client.clientTypeName ?? client.clientType),
                      ('Client code', client.clientCode),
                      ('Contact person', client.contactPerson),
                      ('Email', client.email),
                      ('Phone', client.phone),
                      ('Address', client.address),
                      ('Industry', client.industry),
                      ('Department', client.departmentName),
                      ('Account manager', client.accountManagerName),
                      ('Linked records', '${client.documentCount}'),
                      ('Created', [_shortDate(client.createdAt), if (client.createdByName != null) 'by ${client.createdByName}'].join(' ')),
                      ('Last activity', _shortDate(client.lastActivityAt)),
                      ('Notes', client.notes),
                    ],
                  ),
                  ClientIdentifiersPanel(clientId: client.id),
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
                      OutlinedButton.icon(
                        onPressed: () => _linkRecords(context, ref),
                        icon: const Icon(Icons.link, size: 16),
                        label: const Text('Link record'),
                      ),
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
            section('LINKED RECORDS (${docs?.length ?? client.documentCount})'),
            if (docsAsync.isLoading && docs == null) const LinearProgressIndicator(minHeight: 2),
            if (docsAsync.hasError)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(docsAsync.error is ApiException ? (docsAsync.error as ApiException).message : '${docsAsync.error}'),
              ),
            if (docs != null && docs.isEmpty)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text('No records linked yet.', style: TextStyle(fontSize: 12, color: tokens.ink3)),
              ),
            for (final d in docs ?? const <DocumentRecord>[]) ...[
              ListTile(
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
              ),
              Divider(height: 1, color: tokens.line),
            ],
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

/// Older extra checklists a client may still have (from before one checklist
/// per client). Only shown when there are any besides the main one.
class _OtherChecklists extends ConsumerWidget {
  const _OtherChecklists({required this.client});

  final ClientRow client;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final primary = ref.watch(clientPrimaryChecklistProvider(client.id)).valueOrNull;
    final all = ref.watch(clientChecklistsProvider(client.id)).valueOrNull ?? const <ClientChecklist>[];
    final others = all.where((c) => c.id != primary?.id).toList();
    if (primary == null || others.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('Also has:', style: TextStyle(fontSize: 11.5, color: tokens.ink3)),
          for (final c in others)
            ActionChip(
              visualDensity: VisualDensity.compact,
              avatar: const Icon(Icons.checklist_rtl, size: 14),
              label: Text('${c.type.name} · ${c.counters.available}/${c.counters.total}', style: const TextStyle(fontSize: 11.5)),
              onPressed: () => context.go(clientChecklistPath(client.id, c.id)),
            ),
        ],
      ),
    );
  }
}

/// Create or edit a client.
Future<void> showClientEditor(BuildContext context, WidgetRef ref, {ClientRow? existing}) async {
  final saved = await showDialog<Object>(
    context: context,
    builder: (_) => _ClientEditor(existing: existing),
  );
  if (saved == null || saved == false) return;
  ref.invalidate(clientsListProvider);
  if (existing != null) {
    ref.invalidate(clientDetailProvider(existing.id));
    ref.invalidate(clientChecklistsProvider(existing.id));
  }
  if (saved is ({int id, List<String> opened})) {
    ref.read(_selectedClientProvider.notifier).state = saved.id;
    if (saved.opened.isNotEmpty && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Client created with checklist: ${saved.opened.join(', ')}')));
    }
  }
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
  late int? _clientTypeId = widget.existing?.clientTypeId;
  final Map<int, String> _identifiers = {};
  bool _identifiersLoaded = false;
  late String _status = widget.existing?.status ?? 'active';
  late int? _departmentId = widget.existing?.departmentId;
  late int? _managerId = widget.existing?.accountManagerId;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing == null) {
      _identifiersLoaded = true;
      return;
    }
    ref
        .read(clientsApiProvider)
        .get(existing.id)
        .then(
          (detail) {
            if (!mounted) return;
            setState(() {
              for (final i in (detail['identifiers'] as List? ?? const []).whereType<Map>()) {
                _identifiers[(i['identifier_type_id'] as num).toInt()] = '${i['value']}';
              }
              _identifiersLoaded = true;
            });
          },
          onError: (_) {
            if (mounted) setState(() => _identifiersLoaded = true);
          },
        );
  }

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
    if (_clientTypeId == null) {
      setState(() => _error = 'Choose a client type');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final fields = <String, dynamic>{
      'name': _name.text.trim(),
      'clientCode': _code.text.trim(),
      'clientTypeId': _clientTypeId,
      'identifiers': [
        for (final e in _identifiers.entries) {'identifierTypeId': e.key, 'value': e.value.trim()},
      ],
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
      Object result = true;
      final List<Map<String, dynamic>> warnings;
      if (widget.existing == null) {
        final r = await api.create(fields);
        warnings = r.warnings;
        result = (id: r.id, opened: r.checklistsOpened);
      } else {
        warnings = await api.update(widget.existing!.id, fields);
      }
      if (!mounted) return;
      if (warnings.isNotEmpty) await showDuplicateWarnings(context, warnings);
      if (mounted) Navigator.of(context).pop(result);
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
    final config = ref.watch(clientConfigProvider).valueOrNull;
    final types = config?.types.where((t) => t.isActive || t.id == _clientTypeId).toList() ?? const <ClientTypeDef>[];
    final type = types.where((t) => t.id == _clientTypeId).firstOrNull;
    Widget field(TextEditingController c, String label, {int lines = 1}) => TextField(
      controller: c,
      maxLines: lines,
      decoration: InputDecoration(labelText: label, isDense: true),
    );
    final stacked = MediaQuery.sizeOf(context).width < 640;
    Widget pair(Widget a, Widget b) => stacked
        ? Column(children: [a, const SizedBox(height: 10), b])
        : Row(
            children: [
              Expanded(child: a),
              const SizedBox(width: 10),
              Expanded(child: b),
            ],
          );

    return AlertDialog(
      title: Text(widget.existing == null ? 'New client' : 'Edit ${widget.existing!.name}'),
      content: SizedBox(
        width: stacked ? double.maxFinite : 600,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              pair(field(_name, 'Name *'), field(_code, 'Client code')),
              const SizedBox(height: 10),
              pair(
                DropdownButtonFormField<int>(
                  initialValue: type?.id,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Client type *', isDense: true),
                  items: [
                    for (final t in types)
                      DropdownMenuItem(
                        value: t.id,
                        child: Row(
                          children: [
                            Icon(t.category == 'individual' ? Icons.person_outline : Icons.business_outlined, size: 16),
                            const SizedBox(width: 6),
                            Flexible(child: Text(t.name, overflow: TextOverflow.ellipsis)),
                          ],
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() => _clientTypeId = v),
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
              if (widget.existing == null && type != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Icon(Icons.checklist_rtl, size: 15, color: type.checklists.isEmpty ? context.tokens.ink3 : context.tokens.ok),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          type.checklists.isEmpty
                              ? '${type.name} clients start with no checklist (set one in Settings → Clients).'
                              : 'Starts with: ${type.checklists.map((c) => c.name).join(', ')}',
                          style: TextStyle(fontSize: 12, color: context.tokens.ink2),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 14),
              if (config == null || !_identifiersLoaded)
                const LinearProgressIndicator()
              else
                ClientIdentifierFields(
                  key: ValueKey('ids-${type?.id}'),
                  config: config,
                  type: type,
                  values: _identifiers,
                  excludeClientId: widget.existing?.id,
                  onChanged: (v) => setState(() {
                    _identifiers
                      ..clear()
                      ..addAll(v);
                  }),
                ),
              const SizedBox(height: 4),
              pair(field(_contact, type?.category == 'individual' ? 'Next of kin / contact' : 'Contact person'), field(_industry, 'Industry')),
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
                  items: [
                    const DropdownMenuItem(value: null, child: Text('—')),
                    for (final d in departments) DropdownMenuItem(value: d.id, child: Text(d.name)),
                  ],
                  onChanged: (v) => setState(() => _departmentId = v),
                ),
                DropdownButtonFormField<int?>(
                  initialValue: _managerId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Account manager', isDense: true),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('—')),
                    for (final u in users) DropdownMenuItem(value: u.id, child: Text(u.fullName)),
                  ],
                  onChanged: (v) => setState(() => _managerId = v),
                ),
              ),
              const SizedBox(height: 10),
              field(_notes, 'Notes', lines: 3),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(_error!, style: TextStyle(color: context.tokens.bad)),
                ),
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

/// Label / value pairs, two columns, skipping empty values.
class _DetailsGrid extends StatelessWidget {
  const _DetailsGrid({required this.rows});

  final List<(String, String?)> rows;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('DETAILS', style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 4),
        for (final (label, value) in rows)
          if (value != null && value.trim().isNotEmpty && value != '—')
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 130,
                    child: Text(label, style: TextStyle(fontSize: 12, color: tokens.ink2)),
                  ),
                  Expanded(
                    child: SelectableText(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
