import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/access/access.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/auth/auth_providers.dart';
import '../../../core/auth/module_access.dart';
import '../../../core/models/access_request_row.dart';
import '../../../core/models/permission_matrix_cell.dart';
import '../../../core/models/role_row.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/pspf_tokens.dart';
import '../../../core/theme/ui_config.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/result_dialog.dart';
import '../../../core/widgets/stat_grid.dart';
import '../../users/providers/users_providers.dart';
import '../providers/permissions_providers.dart';
import 'create_role_dialog.dart';

class PermissionsHomeScreen extends ConsumerWidget {
  const PermissionsHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matrixAsync = ref.watch(permissionMatrixProvider);
    final rolesAsync = ref.watch(rolesProvider);
    final roles = rolesAsync.valueOrNull ?? const <RoleRow>[];
    final requests = ref.watch(accessRequestsQueueProvider).valueOrNull;
    final access = ref.watch(accessProvider);
    final tokens = context.tokens;

    return SingleChildScrollView(
      padding: context.ui.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Folder & Document Access', style: Theme.of(context).textTheme.titleLarge),
          Text('Roles, what each may do in every module, and who can open which records', style: TextStyle(fontSize: 12, color: tokens.ink2)),
          const SizedBox(height: 14),
          StatGrid(
            items: [
              StatItem(Icons.badge_outlined, 'Roles', rolesAsync.hasValue ? '${roles.length}' : '…'),
              StatItem(Icons.people_outline, 'People in roles', rolesAsync.hasValue ? '${roles.fold<int>(0, (s, r) => s + r.userCount)}' : '…'),
              StatItem(
                Icons.inbox_outlined,
                'Pending requests',
                requests == null ? '—' : '${requests.length}',
                color: (requests?.isNotEmpty ?? false) ? tokens.warn : null,
              ),
              StatItem(Icons.visibility_off_outlined, 'Own-records roles', '${roles.where((r) => r.dataScope == 'own').length}'),
              StatItem(
                Icons.admin_panel_settings_outlined,
                'Roles that configure',
                '${roles.where((r) => r.configScope != 'none' || r.name == 'System Administrator').length}',
              ),
              StatItem(
                Icons.toggle_off_outlined,
                'Modules off',
                '${access.disabledModules.length}',
                color: access.disabledModules.isEmpty ? null : tokens.ink3,
              ),
            ],
          ),
          const SizedBox(height: 18),
          const _RolesSection(),
          const SizedBox(height: 24),
          const _AccessRequestsSection(),
          const SizedBox(height: 24),
          Text('ROLE PERMISSIONS & SCOPES', style: Theme.of(context).textTheme.labelSmall),
          Text(
            'Pick a role. Each module has six actions. A role sets the ceiling: folder & document grants decide who may open which records, '
            'but never beyond what the role allows.',
            style: TextStyle(fontSize: 11.5, color: tokens.ink2),
          ),
          const SizedBox(height: 6),
          const _CeilingMap(),
          const SizedBox(height: 10),
          matrixAsync.when(
            loading: () => const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator()),
            error: (e, _) {
              if (e is ApiException && e.isForbidden) {
                return const EmptyState(message: 'The role × module permission matrix is visible to System Administrators only.');
              }
              return Padding(
                padding: const EdgeInsets.all(12),
                child: Text('$e', style: TextStyle(color: context.tokens.bad)),
              );
            },
            data: (cells) => _RoleMatrix(cells: cells, roles: roles),
          ),
          const SizedBox(height: 28),
          _TargetPickerHint(),
        ],
      ),
    );
  }
}

/// Roles list with +New/Edit/Delete — the matrix below it has one row per
/// role here, so creating a role and then granting it module access are two
/// steps on the same screen. Read-only for anyone without 'users' view
/// access; create/edit/delete additionally require System Administrator
/// server-side (see backend/routes/roles.routes.js) — a non-admin viewer
/// just won't see the action buttons succeed (403 surfaces as a snackbar).
class _RolesSection extends ConsumerWidget {
  const _RolesSection();

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<({String name, String? description, bool mfaRequired})>(context: context, builder: (_) => const CreateRoleDialog());
    if (result == null) return;

    try {
      await ref.read(rolesApiProvider).create(name: result.name, description: result.description, mfaRequired: result.mfaRequired);
      ref.invalidate(rolesProvider);
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Role created.')));
    } on ApiException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, RoleRow row) async {
    final result = await showDialog<({String name, String? description, bool mfaRequired})>(
      context: context,
      builder: (_) => CreateRoleDialog(initialName: row.name, initialDescription: row.description, initialMfaRequired: row.mfaRequired),
    );
    if (result == null) return;

    try {
      await ref.read(rolesApiProvider).update(row.id, name: result.name, description: result.description, mfaRequired: result.mfaRequired);
      ref.invalidate(rolesProvider);
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Role updated.')));
    } on ApiException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, RoleRow row) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete "${row.name}"?',
      body: 'Refused if any user or workflow step still uses this role.',
      okLabel: 'Delete',
      danger: true,
    );
    if (confirmed == null) return;

    try {
      await ref.read(rolesApiProvider).delete(row.id);
      ref.invalidate(rolesProvider);
      if (context.mounted) await ResultDialog.showSuccess(context, 'Role deleted.');
    } on ApiException catch (e) {
      if (context.mounted) await ResultDialog.showError(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final rolesAsync = ref.watch(rolesProvider);

    return Container(
      clipBehavior: context.ui.cardClip,
      decoration: BoxDecoration(borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line), color: tokens.surf),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Text('ROLES', style: textTheme.labelSmall),
                const Spacer(),
                const CollectionViewToggle(page: 'roles'),
                const SizedBox(width: 8),
                TextButton(onPressed: () => _create(context, ref), child: const Text('+ New')),
              ],
            ),
          ),
          rolesAsync.when(
            loading: () => const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator()),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(12),
              child: Text(e is ApiException ? e.message : '$e', style: TextStyle(color: tokens.bad, fontSize: 12)),
            ),
            data: (rows) {
              if (rows.isEmpty) return const Padding(padding: EdgeInsets.all(12), child: Text('No roles defined.'));
              List<Widget> scopeChips(RoleRow r) => [
                TagChip(
                  'Sees: ${kDataScopeLabels[r.name == 'System Administrator' ? 'company' : r.dataScope]?.$1 ?? r.dataScope}',
                  color: tokens.accD,
                  icon: Icons.visibility_outlined,
                ),
                TagChip(
                  'Configures: ${kConfigScopeLabels[r.name == 'System Administrator' ? 'company' : r.configScope]?.$1 ?? r.configScope}',
                  color: tokens.acc2,
                  icon: Icons.tune,
                ),
                TagChip('${r.userCount} user${r.userCount == 1 ? '' : 's'}', icon: Icons.person_outline),
              ];
              if (ref.watch(collectionViewProvider('roles')) == CollectionView.grid) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                  child: EntityGrid(
                    shrinkWrap: true,
                    tileHeight: 150,
                    children: [
                      for (final r in rows)
                        EntityCard(
                          leading: Icon(Icons.badge_outlined, color: tokens.accD),
                          title: r.name,
                          subtitle: r.description ?? (r.isSystemRole ? 'Built-in role' : 'Custom role'),
                          accent: r.isSystemRole ? tokens.accD : tokens.acc2,
                          badges: [
                            ...scopeChips(r),
                            if (r.mfaRequired) TagChip('MFA', color: tokens.warn, icon: Icons.lock_outline),
                          ],
                          actions: [
                            IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _edit(context, ref, r)),
                            if (!r.isSystemRole)
                              IconButton(
                                tooltip: 'Delete',
                                icon: Icon(Icons.delete_outline, size: 18, color: tokens.bad),
                                onPressed: () => _delete(context, ref, r),
                              ),
                          ],
                        ),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  for (final r in rows)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: tokens.line)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(r.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                    if (r.mfaRequired) ...[const SizedBox(width: 6), Text('MFA required', style: TextStyle(fontSize: 11, color: tokens.ink2))],
                                    if (r.isSystemRole) ...[const SizedBox(width: 6), Text('· built-in', style: TextStyle(fontSize: 11, color: tokens.ink2))],
                                  ],
                                ),
                                if (r.description != null) Text(r.description!, style: TextStyle(fontSize: 11.5, color: tokens.ink2)),
                                const SizedBox(height: 4),
                                Wrap(spacing: 6, runSpacing: 4, children: scopeChips(r)),
                              ],
                            ),
                          ),
                          OutlinedButton(onPressed: () => _edit(context, ref, r), child: const Text('Edit')),
                          const SizedBox(width: 6),
                          OutlinedButton(onPressed: r.isSystemRole ? null : () => _delete(context, ref, r), child: const Text('Delete')),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Pending self-service access requests (see request_access_dialog.dart /
/// backend/routes/access-requests.routes.js). Query is [silent403] so a
/// non-approver landing on this shared screen doesn't get bounced just
/// because this one section is gated behind 'permissions' edit access.
class _AccessRequestsSection extends ConsumerWidget {
  const _AccessRequestsSection();

  Future<void> _approve(BuildContext context, WidgetRef ref, AccessRequestRow row) async {
    try {
      await ref.read(accessRequestsApiProvider).approve(row.id);
      ref.invalidate(accessRequestsQueueProvider);
      if (context.mounted) await ResultDialog.showSuccess(context, 'Access request approved.');
    } on ApiException catch (e) {
      if (context.mounted) await ResultDialog.showError(context, e.message);
    }
  }

  Future<void> _deny(BuildContext context, WidgetRef ref, AccessRequestRow row) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Deny ${row.requesterName ?? 'this user'}\'s request for ${row.requestedLevel.replaceAll('_', ' ')} access?',
      danger: true,
    );
    if (confirmed == null) return;

    try {
      await ref.read(accessRequestsApiProvider).deny(row.id);
      ref.invalidate(accessRequestsQueueProvider);
      if (context.mounted) await ResultDialog.showSuccess(context, 'Access request denied.');
    } on ApiException catch (e) {
      if (context.mounted) await ResultDialog.showError(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final queueAsync = ref.watch(accessRequestsQueueProvider);

    return Container(
      clipBehavior: context.ui.cardClip,
      decoration: BoxDecoration(borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line), color: tokens.surf),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Text('PENDING ACCESS REQUESTS', style: textTheme.labelSmall),
          ),
          queueAsync.when(
            loading: () => const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator()),
            error: (e, _) {
              if (e is ApiException && e.isForbidden) {
                return const EmptyState(message: 'Access requests are visible to approvers only.');
              }
              return Padding(
                padding: const EdgeInsets.all(12),
                child: Text(e is ApiException ? e.message : '$e', style: TextStyle(color: tokens.bad, fontSize: 12)),
              );
            },
            data: (rows) {
              if (rows.isEmpty) return const Padding(padding: EdgeInsets.all(12), child: Text('No pending requests.'));
              return Column(
                children: [
                  for (final row in rows)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: tokens.line)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(row.requesterName ?? '#${row.requesterId}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                    const SizedBox(width: 6),
                                    Text(
                                      'wants ${row.requestedLevel.replaceAll('_', ' ')} on ${row.targetType} #${row.targetId}',
                                      style: TextStyle(fontSize: 11.5, color: tokens.ink2),
                                    ),
                                  ],
                                ),
                                if (row.reason != null && row.reason!.isNotEmpty) Text(row.reason!, style: TextStyle(fontSize: 11.5, color: tokens.ink2)),
                              ],
                            ),
                          ),
                          OutlinedButton(onPressed: () => _approve(context, ref, row), child: const Text('Approve')),
                          const SizedBox(width: 6),
                          OutlinedButton(
                            onPressed: () => _deny(context, ref, row),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: tokens.bad,
                              side: BorderSide(color: tokens.bad),
                            ),
                            child: const Text('Deny'),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TargetPickerHint extends StatelessWidget {
  const _TargetPickerHint();

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      message:
          'Folder and document access lists are managed per-target. Open a folder in Repository or a record '
          'in the Viewer and choose "Manage access".',
      action: OutlinedButton(onPressed: () => context.go(RoutePaths.repository), child: const Text('Go to Repository')),
    );
  }
}

/// Per-role permission editor: pick a role, then every module (grouped)
/// against the six actions — View, Create, Edit, Delete, Export/download,
/// Configure. Ticking any action also grants View (the server enforces
/// the same rule). Modules a company has switched off are marked.
class _RoleMatrix extends ConsumerStatefulWidget {
  const _RoleMatrix({required this.cells, required this.roles});

  final List<PermissionMatrixCell> cells;
  final List<RoleRow> roles;

  @override
  ConsumerState<_RoleMatrix> createState() => _RoleMatrixState();
}

class _RoleMatrixState extends ConsumerState<_RoleMatrix> {
  int? _roleId;
  final _busy = <String>{};

  PermissionMatrixCell _cell(int roleId, String module) => widget.cells.firstWhere(
    (c) => c.roleId == roleId && c.module == module,
    orElse: () => PermissionMatrixCell(roleId: roleId, module: module, canView: false, canEdit: false),
  );

  static Map<String, bool> _actionsOf(PermissionMatrixCell c) => {
    'view': c.canView,
    'create': c.canCreate,
    'edit': c.canEdit,
    'delete': c.canDelete,
    'export': c.canExport,
    'configure': c.canConfigure,
  };

  Future<void> _save(RoleRow role, String module, Map<String, bool> actions) async {
    final me = ref.read(currentUserProvider);
    if (me?.roleId == role.id && module == 'permissions' && !(actions['view'] ?? false)) {
      final ok = await ConfirmDialog.show(
        context,
        title: 'Remove your own access to Folder & document access?',
        body: 'You are changing your own role (${role.name}).',
        note: 'You will no longer open folder/document access screens. This matrix stays available to System Administrators.',
        okLabel: 'Remove my own access',
        danger: true,
      );
      if (ok == null) return;
    }
    // Any action implies view.
    if (actions.entries.any((e) => e.key != 'view' && e.value)) actions['view'] = true;
    setState(() => _busy.add(module));
    try {
      await ref.read(accessApiProvider).updateMatrixCell(roleId: role.id, module: module, actions: actions);
      ref.invalidate(permissionMatrixProvider);
      ref.invalidate(myAccessProvider);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy.remove(module));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final roles = widget.roles;
    if (roles.isEmpty) return const EmptyState(message: 'No roles defined.');
    final role = roles.firstWhere((r) => r.id == _roleId, orElse: () => roles.first);
    final meta = ref.watch(accessMetaProvider).valueOrNull;
    final access = ref.watch(accessProvider);
    final actions = meta?.actions ?? kActionLabels.keys.toList();
    final modules = meta?.modules ?? [for (final m in kPermissionModules) (key: m, label: m, group: 'Modules')];
    final groups = <String, List<({String key, String label, String group})>>{};
    for (final m in modules) {
      groups.putIfAbsent(m.group, () => []).add(m);
    }
    final isAdminRole = role.name == 'System Administrator';

    return Container(
      clipBehavior: context.ui.cardClip,
      decoration: BoxDecoration(borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line), color: tokens.surf),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(10),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [for (final r in roles) ChoiceChip(label: Text(r.name), selected: r.id == role.id, onSelected: (_) => setState(() => _roleId = r.id))],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: _RoleScopeEditor(role: role),
          ),
          if (isAdminRole)
            Container(
              padding: const EdgeInsets.all(10),
              color: tokens.info.withValues(alpha: 0.08),
              child: Text(
                'System Administrator always has every action (it can never lock itself out). Feature flags still apply.',
                style: TextStyle(fontSize: 11.5, color: tokens.ink2),
              ),
            ),
          LayoutBuilder(
            builder: (context, box) {
              final fill = box.maxWidth >= 760;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: fill ? box.maxWidth : 760,
                  child: Table(
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    columnWidths: {
                      0: const FlexColumnWidth(3),
                      for (var i = 0; i < actions.length; i++) i + 1: const FlexColumnWidth(1),
                      actions.length + 1: const FixedColumnWidth(70),
                    },
                    border: TableBorder(
                      horizontalInside: BorderSide(color: tokens.line),
                      top: BorderSide(color: tokens.line),
                    ),
                    children: [
                      TableRow(
                        decoration: BoxDecoration(color: tokens.surf2),
                        children: [
                          const Padding(
                            padding: EdgeInsets.all(8),
                            child: Text('Module', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                          ),
                          for (final a in actions)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 6, 4, 2),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    kActionLabels[a] ?? a,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5),
                                  ),
                                  Builder(
                                    builder: (context) {
                                      final on = modules.where((m) => isAdminRole || (_actionsOf(_cell(role.id, m.key))[a] ?? false)).length;
                                      return Tooltip(
                                        message: on == modules.length
                                            ? 'Clear ${kActionLabels[a] ?? a} for every module'
                                            : 'Allow ${kActionLabels[a] ?? a} in every module',
                                        child: Checkbox(
                                          tristate: true,
                                          visualDensity: VisualDensity.compact,
                                          value: on == modules.length ? true : (on == 0 ? false : null),
                                          onChanged: isAdminRole || _busy.isNotEmpty
                                              ? null
                                              : (_) => _setColumn(role, modules.map((m) => m.key).toList(), a, on != modules.length),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          const Padding(
                            padding: EdgeInsets.all(8),
                            child: Text(
                              'All',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5),
                            ),
                          ),
                        ],
                      ),
                      for (final g in groups.entries) ...[
                        TableRow(
                          decoration: BoxDecoration(color: tokens.surf2.withValues(alpha: 0.5)),
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
                              child: Text(g.key.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
                            ),
                            for (var i = 0; i <= actions.length; i++) const SizedBox.shrink(),
                          ],
                        ),
                        for (final m in g.value)
                          () {
                            final cell = _cell(role.id, m.key);
                            final current = _actionsOf(cell);
                            final busy = _busy.contains(m.key);
                            final off = !access.isEnabled(m.key);
                            final all = actions.every((a) => isAdminRole || (current[a] ?? false));
                            return TableRow(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  child: Row(
                                    children: [
                                      Flexible(
                                        child: Text(m.label, style: const TextStyle(fontSize: 12.5), overflow: TextOverflow.ellipsis),
                                      ),
                                      if (off) ...[const SizedBox(width: 6), TagChip('Off', color: tokens.ink3, icon: Icons.toggle_off_outlined)],
                                    ],
                                  ),
                                ),
                                for (final a in actions)
                                  Center(
                                    child: Checkbox(
                                      value: isAdminRole || (current[a] ?? false),
                                      onChanged: isAdminRole || busy ? null : (v) => _save(role, m.key, {...current, a: v ?? false}),
                                    ),
                                  ),
                                Center(
                                  child: IconButton(
                                    tooltip: all ? 'Clear all' : 'Allow all',
                                    icon: Icon(all ? Icons.remove_done : Icons.done_all, size: 18),
                                    onPressed: isAdminRole || busy ? null : () => _save(role, m.key, {for (final a in actions) a: !all}),
                                  ),
                                ),
                              ],
                            );
                          }(),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Sets one action (column) for every module of the role.
  Future<void> _setColumn(RoleRow role, List<String> modules, String action, bool value) async {
    final ok = await ConfirmDialog.show(
      context,
      title: '${value ? 'Allow' : 'Clear'} "${kActionLabels[action] ?? action}" in every module for ${role.name}?',
      okLabel: value ? 'Allow everywhere' : 'Clear everywhere',
      danger: !value,
    );
    if (ok == null) return;
    for (final m in modules) {
      final current = _actionsOf(_cell(role.id, m));
      if ((current[action] ?? false) == value) continue;
      if (action == 'view' && !value) {
        // Clearing view clears everything in that module.
        await _save(role, m, {for (final k in current.keys) k: false});
      } else {
        await _save(role, m, {...current, action: value});
      }
    }
  }
}

/// How role actions become what someone may do on a record.
class _CeilingMap extends StatelessWidget {
  const _CeilingMap();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    const rows = [
      ('Repository → View', 'View, Preview'),
      ('Repository → Export', 'Download, Print'),
      ('Repository → Edit', 'Edit metadata, Move, Share links'),
      ('Repository → Delete', 'Delete'),
      ('Versions → Create', 'New versions'),
      ('Comments → Create', 'Comment'),
      ('Permissions → Edit', 'Manage access'),
    ];
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: tokens.info.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(6)),
      child: Wrap(
        spacing: 18,
        runSpacing: 4,
        children: [
          for (final (rule, caps) in rows)
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: rule,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5),
                  ),
                  TextSpan(
                    text: '  →  $caps',
                    style: TextStyle(fontSize: 11.5, color: tokens.ink2),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A role's scopes: which records it sees (data scope) and how far it may
/// configure people and departments (config scope).
class _RoleScopeEditor extends ConsumerStatefulWidget {
  const _RoleScopeEditor({required this.role});

  final RoleRow role;

  @override
  ConsumerState<_RoleScopeEditor> createState() => _RoleScopeEditorState();
}

class _RoleScopeEditorState extends ConsumerState<_RoleScopeEditor> {
  bool _busy = false;

  Future<void> _set({String? data, String? config}) async {
    setState(() => _busy = true);
    try {
      await ref.read(accessApiProvider).updateRoleScopes(widget.role.id, dataScope: data, configScope: config);
      ref.invalidate(rolesProvider);
      ref.invalidate(myAccessProvider);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final role = widget.role;
    final admin = role.name == 'System Administrator';
    Widget picker(String title, IconData icon, String value, Map<String, (String, String)> options, void Function(String) onPick) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          border: Border.all(color: tokens.line),
          borderRadius: context.ui.cardRadius,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: tokens.accD),
                const SizedBox(width: 6),
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
              ],
            ),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              segments: [
                for (final o in options.entries)
                  ButtonSegment(
                    value: o.key,
                    label: Text(o.value.$1, style: const TextStyle(fontSize: 11.5)),
                  ),
              ],
              selected: {admin ? options.keys.last : value},
              onSelectionChanged: admin || _busy ? null : (s) => onPick(s.first),
            ),
            const SizedBox(height: 6),
            Text(options[admin ? options.keys.last : value]?.$2 ?? '', style: TextStyle(fontSize: 11, color: tokens.ink2)),
          ],
        ),
      ),
    );
    return Opacity(
      opacity: _busy ? 0.6 : 1,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          picker('What ${role.name} can see', Icons.visibility_outlined, role.dataScope, kDataScopeLabels, (v) => _set(data: v)),
          const SizedBox(width: 10),
          picker('How far it can configure', Icons.tune, role.configScope, kConfigScopeLabels, (v) => _set(config: v)),
        ],
      ),
    );
  }
}
