import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/access/access.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/theme/pspf_tokens.dart';
import '../../../core/theme/ui_config.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/result_dialog.dart';
import '../../../core/widgets/stat_grid.dart';
import '../../document_viewer/providers/viewer_providers.dart';
import '../../repository/providers/repository_providers.dart';
import 'grant_access_dialog.dart';
import 'request_access_dialog.dart';

/// One grant on the target or inherited from a folder above it.
class AccessGrant {
  AccessGrant(this.json);

  final Map<String, dynamic> json;

  int get id => json['id'] as int;
  String get principalType => '${json['principal_type']}';
  int get principalId => json['principal_id'] as int;
  String get principalName => '${json['principal_name'] ?? '#$principalId'}';
  String get permissionLevel => '${json['permission_level']}';
  String? get capabilities => json['capabilities'] as String?;
  List<String> get capabilityList => ((json['capability_list'] as List?) ?? const []).map((e) => '$e').toList();
  bool get inherited => json['source'] != 'own';
  String? get sourcePath => json['source_path'] as String?;
  bool get canManage => json['can_manage'] == true;
  String? get grantedBy => json['granted_by_name'] as String?;
  String? get grantedAt => json['granted_at'] as String?;
}

typedef _Target = (String, String);

final _grantsProvider = FutureProvider.autoDispose.family<({List<AccessGrant> own, List<AccessGrant> inherited, bool canManage}), _Target>((ref, t) async {
  final data = await ref.watch(permissionsApiProvider).grants(t.$1, t.$2);
  List<AccessGrant> parse(String k) => ((data[k] as List?) ?? const []).whereType<Map<String, dynamic>>().map(AccessGrant.new).toList();
  return (own: parse('own'), inherited: parse('inherited'), canManage: data['can_manage'] == true);
});

final _effectiveProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, _Target>(
  (ref, t) => ref.watch(permissionsApiProvider).effective(t.$1, t.$2),
);

const _principalIcons = {'user': Icons.person_outline, 'group': Icons.groups_outlined, 'department': Icons.apartment_outlined};

/// Access to one folder or record, made explicit:
///  * Who has access — every user, each permission they actually hold here
///    (view/visible, preview, download, print, edit, delete, ...) and why
///    (a grant to them, their group or department, inherited from a
///    folder, administrator, or open because nothing restricts it).
///  * Grants — what has been granted here and above; change or revoke
///    where you're allowed to (inherited grants are changed on their folder,
///    or here when you manage that folder too).
class PermissionsTargetScreen extends ConsumerWidget {
  const PermissionsTargetScreen({super.key, required this.targetType, required this.targetId});

  final String targetType;
  final String targetId;

  _Target get _t => (targetType, targetId);

  void _refresh(WidgetRef ref) {
    ref.invalidate(_grantsProvider(_t));
    ref.invalidate(_effectiveProvider(_t));
  }

  Future<void> _requestAccess(BuildContext context, WidgetRef ref, {required int id}) async {
    final result = await showDialog<({String requestedLevel, String? reason})>(context: context, builder: (_) => const RequestAccessDialog());
    if (result == null) return;
    try {
      await ref.read(accessRequestsApiProvider).create(targetType: targetType, targetId: id, requestedLevel: result.requestedLevel, reason: result.reason);
      if (context.mounted) await ResultDialog.showSuccess(context, 'Access request submitted.');
    } on ApiException catch (e) {
      if (context.mounted) await ResultDialog.showError(context, e.message);
    }
  }

  Future<void> _grant(BuildContext context, WidgetRef ref) async {
    final people = ((ref.read(_effectiveProvider(_t)).valueOrNull?['users'] as List?) ?? const []).whereType<Map<String, dynamic>>();
    final result = await showDialog<GrantResult>(
      context: context,
      builder: (_) => GrantAccessDialog(
        targetType: targetType,
        roleBlocked: {
          for (final u in people) u['user_id'] as int: {for (final c in ((u['role_blocked'] as Map?) ?? const {}).keys) '$c': '${u['role_name']}'},
        },
      ),
    );
    if (result == null) return;
    try {
      await ref
          .read(permissionsApiProvider)
          .grant(
            targetType,
            targetId,
            principalType: result.principalType,
            principalId: result.principalId,
            permissionLevel: result.permissionLevel,
            capabilities: result.capabilities,
          );
      _refresh(ref);
      if (context.mounted) await ResultDialog.showSuccess(context, 'Access granted.');
    } on ApiException catch (e) {
      if (context.mounted) await ResultDialog.showError(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (targetType != 'folder' && targetType != 'document') return const EmptyState(message: 'Invalid access target.');
    final id = int.tryParse(targetId);
    if (id == null) return const EmptyState(message: 'Invalid access target.');

    final tokens = context.tokens;
    final grantsAsync = ref.watch(_grantsProvider(_t));
    final docAsync = targetType == 'document' ? ref.watch(documentDetailProvider(id)) : null;
    final folderName = targetType == 'folder' ? ref.watch(foldersProvider).valueOrNull?.where((f) => f.id == id).firstOrNull?.path : null;
    final title = docAsync?.valueOrNull?.title ?? folderName ?? '${targetType[0].toUpperCase()}${targetType.substring(1)} #$targetId';

    return Padding(
      padding: context.ui.pagePadding,
      child: grantsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) {
          if (error is ApiException && error.isForbidden) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("You don't have access to view this item's permissions.", style: TextStyle(color: tokens.ink2)),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => _requestAccess(context, ref, id: id),
                    child: const Text('Request access'),
                  ),
                ],
              ),
            );
          }
          return ErrorState(message: error is ApiException ? error.message : '$error', onRetry: () => _refresh(ref));
        },
        data: (g) {
          final all = [...g.own, ...g.inherited];
          int count(String type) => all.where((e) => e.principalType == type).map((e) => e.principalId).toSet().length;
          return DefaultTabController(
            length: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Records / Access', style: Theme.of(context).textTheme.labelSmall),
                Row(
                  children: [
                    Expanded(
                      child: Text(title, style: Theme.of(context).textTheme.titleMedium, overflow: TextOverflow.ellipsis),
                    ),
                    OutlinedButton(
                      onPressed: () => _requestAccess(context, ref, id: id),
                      child: const Text('Request access'),
                    ),
                    const SizedBox(width: 8),
                    if (g.canManage)
                      ElevatedButton.icon(icon: const Icon(Icons.add, size: 16), onPressed: () => _grant(context, ref), label: const Text('Grant access')),
                  ],
                ),
                const SizedBox(height: 12),
                StatGrid(
                  items: [
                    StatItem(Icons.key_outlined, 'Grants here', '${g.own.length}'),
                    StatItem(Icons.account_tree_outlined, 'Inherited', '${g.inherited.length}'),
                    StatItem(Icons.person_outline, 'Users', '${count('user')}'),
                    StatItem(Icons.groups_outlined, 'Groups', '${count('group')}'),
                    StatItem(Icons.apartment_outlined, 'Departments', '${count('department')}'),
                    StatItem(
                      Icons.public_outlined,
                      'Default',
                      all.isEmpty ? 'Open' : 'Restricted',
                      color: all.isEmpty ? tokens.ok : tokens.acc,
                      tooltip: all.isEmpty ? 'No grants: everyone whose role allows Repository access' : 'Only the people granted below (and administrators)',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [
                    Tab(text: 'Who has access'),
                    Tab(text: 'Grants'),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: TabBarView(
                    children: [
                      _WhoHasAccess(target: _t, grants: g, onChanged: () => _refresh(ref)),
                      _GrantsTab(target: _t, grants: g, onChanged: () => _refresh(ref)),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── Who has access ────────────────────────────────────────────────────

const _matrixCaps = ['view', 'preview', 'download', 'print', 'comment', 'edit', 'upload_version', 'move', 'delete', 'share', 'approve', 'manage_access'];

/// Column headings and icons for the access matrix.
const _capShort = <String, (String, IconData)>{
  'view': ('View', Icons.visibility_outlined),
  'preview': ('Preview', Icons.preview_outlined),
  'download': ('Download', Icons.download_outlined),
  'print': ('Print', Icons.print_outlined),
  'comment': ('Comment', Icons.chat_bubble_outline),
  'edit': ('Edit', Icons.edit_outlined),
  'upload_version': ('Versions', Icons.upload_file_outlined),
  'move': ('Move', Icons.drive_file_move_outline),
  'delete': ('Delete', Icons.delete_outline),
  'share': ('Share', Icons.share_outlined),
  'approve': ('Approve', Icons.how_to_reg_outlined),
  'manage_access': ('Access', Icons.admin_panel_settings_outlined),
};

const _moduleNames = {'repository': 'Repository', 'comments': 'Comments', 'versions': 'Versions', 'permissions': 'Permissions', 'sharing': 'Sharing'};

/// Why a role (or a switched-off module) takes a capability away.
String _blockedWhy(Map<String, dynamic> u, String cap) {
  final rule = ((u['role_blocked'] as Map?) ?? const {})[cap];
  if (rule is! Map) return 'Not allowed';
  final module = _moduleNames[rule['module']] ?? '${rule['module']}';
  if (rule['kind'] == 'feature') return 'The $module module is switched off for this organisation (Settings → Feature flags)';
  final action = kActionLabels['${rule['action']}'] ?? '${rule['action']}';
  return 'Their role, ${u['role_name']}, does not allow $module → $action.\nRole permissions are the ceiling: grants here cannot go beyond it. '
      'Change it in Permissions → Roles.';
}

enum _Cell { granted, roleBlocked, none }

_Cell _cell(Map<String, dynamic> u, String cap) {
  if (((u['capabilities'] as List?) ?? const []).contains(cap)) return _Cell.granted;
  if (((u['role_blocked'] as Map?) ?? const {}).containsKey(cap)) return _Cell.roleBlocked;
  return _Cell.none;
}

class _WhoHasAccess extends ConsumerStatefulWidget {
  const _WhoHasAccess({required this.target, required this.grants, required this.onChanged});

  final _Target target;
  final ({List<AccessGrant> own, List<AccessGrant> inherited, bool canManage}) grants;
  final VoidCallback onChanged;

  @override
  ConsumerState<_WhoHasAccess> createState() => _WhoHasAccessState();
}

class _WhoHasAccessState extends ConsumerState<_WhoHasAccess> {
  String _query = '';
  bool _onlyWithAccess = true;
  final Set<int> _selected = {};
  bool _busy = false;

  static String _reason(String r) => switch (r) {
    'admin' => 'Administrator',
    'granted' => 'Granted',
    'open' => 'Open — no grants',
    'no_module' => 'Role has no Repository access',
    'out_of_scope' => 'Outside their data scope',
    'not_granted' => 'Not granted',
    _ => r,
  };

  Color _reasonColor(PspfTokens t, String r) => switch (r) {
    'admin' => t.accD,
    'granted' => t.ok,
    'open' => t.info,
    _ => t.ink3,
  };

  Future<void> _bulkGrant(List<Map<String, dynamic>> people) async {
    final result = await showDialog<GrantResult>(
      context: context,
      builder: (_) => GrantAccessDialog(
        targetType: widget.target.$1,
        fixedUsers: [for (final u in people) (id: u['user_id'] as int, name: '${u['full_name']}')],
        roleBlocked: {for (final u in people) u['user_id'] as int: _blockedSummary(u)},
      ),
    );
    if (result == null) return;
    setState(() => _busy = true);
    final api = ref.read(permissionsApiProvider);
    final existing = {
      for (final g in widget.grants.own)
        if (g.principalType == 'user') g.principalId: g,
    };
    var done = 0;
    final failures = <String>[];
    for (final u in people) {
      final id = u['user_id'] as int;
      try {
        final g = existing[id];
        if (g != null) {
          await api.updateGrant(g.id, permissionLevel: result.permissionLevel, capabilities: result.capabilities);
        } else {
          await api.grant(
            widget.target.$1,
            widget.target.$2,
            principalType: 'user',
            principalId: id,
            permissionLevel: result.permissionLevel,
            capabilities: result.capabilities,
          );
        }
        done++;
      } on ApiException catch (e) {
        failures.add('${u['full_name']}: ${e.message}');
      }
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _selected.clear();
    });
    widget.onChanged();
    if (failures.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Access set for $done ${done == 1 ? 'person' : 'people'}.')));
    } else {
      await ResultDialog.showError(context, 'Set for $done; not for:\n${failures.join('\n')}');
    }
  }

  Future<void> _bulkRevoke(List<Map<String, dynamic>> people) async {
    final ids = {for (final u in people) u['user_id'] as int};
    final targets = widget.grants.own.where((g) => g.principalType == 'user' && ids.contains(g.principalId) && g.canManage).toList();
    if (targets.isEmpty) {
      await ResultDialog.showError(
        context,
        'None of the selected people has a grant of their own here. Access through a group, department '
        'or folder is changed on that grant (Grants tab).',
      );
      return;
    }
    final ok = await ConfirmDialog.show(
      context,
      title: 'Remove ${targets.length} direct grant(s)?',
      body:
          'They keep access they get another way (group, department or folder grant). With no grants left here, the record is open to '
          'everyone whose role allows Repository access.',
      okLabel: 'Remove',
      danger: true,
    );
    if (ok == null) return;
    setState(() => _busy = true);
    for (final g in targets) {
      try {
        await ref.read(permissionsApiProvider).revoke(g.id);
      } on ApiException {
        // Listed below by the refresh.
      }
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _selected.clear();
    });
    widget.onChanged();
  }

  Map<String, String> _blockedSummary(Map<String, dynamic> u) => {
    for (final e in ((u['role_blocked'] as Map?) ?? const {}).entries) '${e.key}': '${u['role_name']}',
  };

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final async = ref.watch(_effectiveProvider(widget.target));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorState(message: e is ApiException ? e.message : '$e', onRetry: () => ref.invalidate(_effectiveProvider(widget.target))),
      data: (data) {
        final everyone = ((data['users'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
        final users = everyone.where((u) {
          final caps = (u['capabilities'] as List?) ?? const [];
          if (_onlyWithAccess && caps.isEmpty) return false;
          final q = _query.toLowerCase();
          return q.isEmpty || '${u['full_name']} ${u['email']} ${u['role_name']} ${u['department_name']}'.toLowerCase().contains(q);
        }).toList();
        final selectable = users.where((u) => u['reason'] != 'admin').toList();
        final selectedPeople = everyone.where((u) => _selected.contains(u['user_id'])).toList();
        final allSelected = selectable.isNotEmpty && selectable.every((u) => _selected.contains(u['user_id']));
        final someSelected = selectable.any((u) => _selected.contains(u['user_id']));
        final canManage = widget.grants.canManage;

        void toggleAll(bool? v) => setState(() {
          if (allSelected || v == false) {
            _selected.removeAll(selectable.map((u) => u['user_id'] as int));
          } else {
            _selected.addAll(selectable.map((u) => u['user_id'] as int));
          }
        });

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 280,
                  child: TextField(
                    decoration: const InputDecoration(isDense: true, prefixIcon: Icon(Icons.search, size: 18), hintText: 'Find a person, role or department'),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
                FilterChip(label: const Text('Only people with access'), selected: _onlyWithAccess, onSelected: (v) => setState(() => _onlyWithAccess = v)),
                if (canManage)
                  OutlinedButton.icon(
                    onPressed: selectable.isEmpty ? null : () => toggleAll(!allSelected),
                    icon: Icon(allSelected ? Icons.deselect : Icons.select_all, size: 16),
                    label: Text(allSelected ? 'Clear selection' : 'Select all (${selectable.length})'),
                  ),
                Text('${users.length} of ${everyone.length} people', style: TextStyle(color: tokens.ink2, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 8),
            _Legend(restricted: data['restricted'] == true),
            if (canManage && _selected.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: tokens.sel,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: tokens.acc.withValues(alpha: 0.4)),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('${_selected.length} selected', style: const TextStyle(fontWeight: FontWeight.w700)),
                    FilledButton.icon(
                      onPressed: _busy ? null : () => _bulkGrant(selectedPeople),
                      icon: const Icon(Icons.key_outlined, size: 16),
                      label: const Text('Set access…'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : () => _bulkRevoke(selectedPeople),
                      icon: Icon(Icons.remove_circle_outline, size: 16, color: tokens.bad),
                      label: const Text('Remove their grants'),
                    ),
                    TextButton(onPressed: () => setState(_selected.clear), child: const Text('Clear')),
                    if (_busy) const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            Expanded(
              child: users.isEmpty
                  ? const EmptyState(message: 'Nobody matches.')
                  : LayoutBuilder(
                      builder: (context, box) => box.maxWidth < 820
                          ? _cards(context, users, canManage)
                          : _table(context, users, box.maxWidth, canManage, allSelected, someSelected, toggleAll),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _check(Map<String, dynamic> u, bool canManage) {
    if (!canManage) return const SizedBox(width: 40);
    final id = u['user_id'] as int;
    if (u['reason'] == 'admin') {
      return const SizedBox(
        width: 40,
        child: Tooltip(message: 'Administrators always have full access', child: Icon(Icons.shield_outlined, size: 16)),
      );
    }
    return SizedBox(
      width: 40,
      child: Checkbox(value: _selected.contains(id), onChanged: (v) => setState(() => v == true ? _selected.add(id) : _selected.remove(id))),
    );
  }

  Widget _cellIcon(Map<String, dynamic> u, String cap) {
    final tokens = context.tokens;
    final label = kCapabilityLabels[cap]?.$1 ?? cap;
    return switch (_cell(u, cap)) {
      _Cell.granted => Tooltip(
        message: '$label: allowed',
        child: Icon(Icons.check_circle, size: 18, color: tokens.ok),
      ),
      _Cell.roleBlocked => Tooltip(
        message: '$label: ${_blockedWhy(u, cap)}',
        child: Icon(Icons.lock_outline, size: 16, color: tokens.warn),
      ),
      _Cell.none => Tooltip(
        message: '$label: not granted here',
        child: Icon(Icons.remove, size: 16, color: tokens.ink3.withValues(alpha: 0.5)),
      ),
    };
  }

  Widget _why(Map<String, dynamic> u) {
    final tokens = context.tokens;
    final reason = '${u['reason']}';
    final via = ((u['via'] as List?) ?? const []).whereType<Map>().toList();
    final detail = via.isEmpty
        ? null
        : via
              .map(
                (v) =>
                    '${v['principal_type'] == 'user' ? 'Direct' : '${v['principal_type']} ${v['principal_name']}'}'
                    '${v['source'] == 'own' ? '' : ' · from ${v['source_path']}'}',
              )
              .join('\n');
    return Tooltip(
      message: detail ?? _reason(reason),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(color: _reasonColor(tokens, reason).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
            child: Text(
              _reason(reason),
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _reasonColor(tokens, reason)),
            ),
          ),
          if (via.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '${via.first['principal_type'] == 'user' ? 'directly' : 'via ${via.first['principal_name']}'}'
                '${via.first['source'] == 'own' ? '' : ' (inherited)'}${via.length > 1 ? ' +${via.length - 1}' : ''}',
                style: TextStyle(fontSize: 10.5, color: tokens.ink3),
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }

  Widget _person(Map<String, dynamic> u) {
    final tokens = context.tokens;
    final name = '${u['full_name']}';
    return Row(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: tokens.acc.withValues(alpha: 0.12),
          child: Text(
            name.isEmpty ? '?' : name[0].toUpperCase(),
            style: TextStyle(fontSize: 12, color: tokens.accD, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                name,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                [u['role_name'], u['department_name']].whereType<String>().join(' · '),
                style: TextStyle(fontSize: 11, color: tokens.ink3),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _table(
    BuildContext context,
    List<Map<String, dynamic>> users,
    double maxWidth,
    bool canManage,
    bool allSelected,
    bool someSelected,
    ValueChanged<bool?> toggleAll,
  ) {
    final tokens = context.tokens;
    const personW = 250.0;
    const whyW = 170.0;
    const checkW = 40.0;
    final capW = ((maxWidth - personW - whyW - checkW - 2) / _matrixCaps.length).clamp(58.0, 96.0);
    final total = checkW + personW + whyW + capW * _matrixCaps.length;

    final header = Container(
      height: 58,
      decoration: BoxDecoration(
        color: tokens.surf2,
        border: Border(bottom: BorderSide(color: tokens.line)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: checkW,
            child: canManage ? Checkbox(tristate: true, value: allSelected ? true : (someSelected ? null : false), onChanged: toggleAll) : null,
          ),
          SizedBox(
            width: personW,
            child: Text('PERSON', style: _headStyle(tokens)),
          ),
          SizedBox(
            width: whyW,
            child: Text('ACCESS', style: _headStyle(tokens)),
          ),
          for (final c in _matrixCaps)
            SizedBox(
              width: capW,
              child: Tooltip(
                message: '${kCapabilityLabels[c]?.$1 ?? c}: ${kCapabilityLabels[c]?.$2 ?? ''}',
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_capShort[c]!.$2, size: 16, color: tokens.ink2),
                    const SizedBox(height: 3),
                    Text(
                      _capShort[c]!.$1,
                      style: _headStyle(tokens).copyWith(letterSpacing: 0),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );

    final body = ListView.builder(
      itemCount: users.length,
      itemBuilder: (context, i) {
        final u = users[i];
        final sel = _selected.contains(u['user_id']);
        return Container(
          height: 52,
          decoration: BoxDecoration(
            color: sel ? tokens.sel : (i.isOdd ? tokens.surf2.withValues(alpha: 0.35) : null),
            border: Border(bottom: BorderSide(color: tokens.line.withValues(alpha: 0.6))),
          ),
          child: Row(
            children: [
              _check(u, canManage),
              SizedBox(
                width: personW,
                child: Padding(padding: const EdgeInsets.only(right: 8), child: _person(u)),
              ),
              SizedBox(width: whyW, child: _why(u)),
              for (final c in _matrixCaps)
                SizedBox(
                  width: capW,
                  child: Center(child: _cellIcon(u, c)),
                ),
            ],
          ),
        );
      },
    );

    final table = Container(
      clipBehavior: context.ui.cardClip,
      decoration: BoxDecoration(color: tokens.surf, borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line)),
      child: Column(
        children: [
          header,
          Expanded(child: body),
        ],
      ),
    );
    if (total <= maxWidth) return table;
    return Scrollbar(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(width: total, child: table),
      ),
    );
  }

  Widget _cards(BuildContext context, List<Map<String, dynamic>> users, bool canManage) {
    final tokens = context.tokens;
    return ListView.separated(
      itemCount: users.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final u = users[i];
        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _selected.contains(u['user_id']) ? tokens.sel : tokens.surf,
            borderRadius: context.ui.cardRadius,
            border: context.ui.cardBorder(tokens.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _check(u, canManage),
                  Expanded(child: _person(u)),
                  _why(u),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final c in _matrixCaps)
                    Builder(
                      builder: (context) {
                        final state = _cell(u, c);
                        final color = switch (state) {
                          _Cell.granted => tokens.ok,
                          _Cell.roleBlocked => tokens.warn,
                          _Cell.none => tokens.ink3,
                        };
                        return Tooltip(
                          message: state == _Cell.roleBlocked ? _blockedWhy(u, c) : (kCapabilityLabels[c]?.$2 ?? c),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: state == _Cell.none ? null : color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: color.withValues(alpha: state == _Cell.none ? 0.25 : 0.5)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  state == _Cell.granted ? Icons.check : (state == _Cell.roleBlocked ? Icons.lock_outline : Icons.remove),
                                  size: 12,
                                  color: color,
                                ),
                                const SizedBox(width: 3),
                                Text(_capShort[c]!.$1, style: TextStyle(fontSize: 11, color: state == _Cell.none ? tokens.ink3 : tokens.ink)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  TextStyle _headStyle(PspfTokens tokens) => TextStyle(fontWeight: FontWeight.w700, fontSize: 10.5, letterSpacing: 0.4, color: tokens.ink2);
}

/// Explains the three cell states and how roles and grants fit together.
class _Legend extends StatelessWidget {
  const _Legend({required this.restricted});

  final bool restricted;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    Widget item(IconData icon, Color color, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(fontSize: 11.5, color: tokens.ink2)),
      ],
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(color: tokens.info.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(6)),
      child: Wrap(
        spacing: 16,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          item(Icons.check_circle, tokens.ok, 'Allowed'),
          item(Icons.lock_outline, tokens.warn, 'Their role does not allow it (Permissions → Roles)'),
          item(Icons.remove, tokens.ink3, 'Not granted here'),
          Text(
            restricted
                ? 'Roles set the ceiling; the grants on this item decide who, within it.'
                : 'No grants: everyone whose role allows Repository access, up to their role.',
            style: TextStyle(fontSize: 11.5, color: tokens.ink3, fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }
}

// ── Grants ────────────────────────────────────────────────────────────

class _GrantsTab extends ConsumerWidget {
  const _GrantsTab({required this.target, required this.grants, required this.onChanged});

  final _Target target;
  final ({List<AccessGrant> own, List<AccessGrant> inherited, bool canManage}) grants;
  final VoidCallback onChanged;

  Future<void> _edit(BuildContext context, WidgetRef ref, AccessGrant g) async {
    final result = await showDialog<GrantResult>(
      context: context,
      builder: (_) => GrantAccessDialog(
        targetType: target.$1,
        editing: (
          principalType: g.principalType,
          principalId: g.principalId,
          principalName: g.principalName,
          permissionLevel: g.permissionLevel,
          capabilities: g.capabilities?.split(',').where((c) => c.isNotEmpty).toList(),
        ),
      ),
    );
    if (result == null) return;
    try {
      await ref.read(permissionsApiProvider).updateGrant(g.id, permissionLevel: result.permissionLevel, capabilities: result.capabilities);
      onChanged();
      if (context.mounted) await ResultDialog.showSuccess(context, 'Access updated.');
    } on ApiException catch (e) {
      if (context.mounted) await ResultDialog.showError(context, e.message);
    }
  }

  Future<void> _revoke(BuildContext context, WidgetRef ref, AccessGrant g) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Revoke access from ${g.principalName}?',
      body: g.inherited
          ? 'This grant is on "${g.sourcePath}" — revoking it removes it there, for everything in that folder.'
          : 'They keep any access they get another way (a group, department or folder grant).',
      okLabel: 'Revoke',
      danger: true,
    );
    if (confirmed == null) return;
    try {
      await ref.read(permissionsApiProvider).revoke(g.id);
      onChanged();
      if (context.mounted) await ResultDialog.showSuccess(context, 'Access revoked.');
    } on ApiException catch (e) {
      if (context.mounted) await ResultDialog.showError(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    Widget list(List<AccessGrant> items) => Column(
      children: [
        for (final g in items)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: tokens.line)),
            ),
            child: Row(
              children: [
                Icon(_principalIcons[g.principalType] ?? Icons.person_outline, size: 18, color: tokens.accD),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              g.principalName,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          TagChip(g.principalType, color: tokens.info),
                          const SizedBox(width: 6),
                          TagChip(g.capabilities != null && g.capabilities!.isNotEmpty ? 'custom' : g.permissionLevel.replaceAll('_', ' '), color: tokens.acc),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(g.capabilityList.map((c) => kCapabilityLabels[c]?.$1 ?? c).join(', '), style: TextStyle(fontSize: 11.5, color: tokens.ink2)),
                      Text(
                        [
                          if (g.inherited) 'From ${g.sourcePath}',
                          if (g.grantedBy != null) 'granted by ${g.grantedBy}',
                          if (g.grantedAt != null) g.grantedAt!.split('T').first,
                        ].join(' · '),
                        style: TextStyle(fontSize: 10.5, color: tokens.ink3),
                      ),
                    ],
                  ),
                ),
                if (g.canManage) ...[
                  IconButton(tooltip: 'Change what this allows', icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _edit(context, ref, g)),
                  IconButton(
                    tooltip: 'Revoke',
                    icon: Icon(Icons.remove_circle_outline, size: 18, color: tokens.bad),
                    onPressed: () => _revoke(context, ref, g),
                  ),
                ] else
                  Tooltip(
                    message: 'You cannot change this grant',
                    child: Icon(Icons.lock_outline, size: 16, color: tokens.ink3),
                  ),
              ],
            ),
          ),
      ],
    );

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('GRANTED HERE', style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 4),
          if (grants.own.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                grants.inherited.isEmpty
                    ? 'No grants — open to everyone whose role allows Repository access.'
                    : 'No grants here; the inherited grants below apply.',
                style: TextStyle(color: tokens.ink2, fontSize: 12.5),
              ),
            )
          else
            list(grants.own),
          if (grants.inherited.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text('INHERITED FROM FOLDERS ABOVE', style: Theme.of(context).textTheme.labelSmall),
            Text('A grant here for the same person, group or department replaces what they inherit.', style: TextStyle(fontSize: 11.5, color: tokens.ink2)),
            const SizedBox(height: 4),
            list(grants.inherited),
          ],
        ],
      ),
    );
  }
}
