import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../../core/router/route_paths.dart';
import '../../../core/widgets/stat_grid.dart';
import '../../people/people_graph.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/models/department_row.dart';
import '../../../core/theme/pspf_tokens.dart';
import '../../../core/theme/ui_config.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/result_dialog.dart';
import '../../../core/widgets/status_chip.dart';
import '../providers/departments_providers.dart';
import 'create_department_dialog.dart';
import 'edit_department_dialog.dart';

/// Every record filed under a department, in the Repository.
String departmentRecordsLink(DepartmentRow d) =>
    Uri(path: RoutePaths.repository, queryParameters: {'departmentId': '${d.id}', 'label': 'Department: ${d.name}'}).toString();

class DepartmentsScreen extends ConsumerWidget {
  const DepartmentsScreen({super.key, this.embedded = false});

  /// Inside People & Organisation (no page padding / title).
  final bool embedded;

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<({String name, String description})>(
      context: context,
      builder: (_) => const CreateDepartmentDialog(),
    );
    if (result == null) return;

    try {
      await ref.read(departmentsApiProvider).create(name: result.name, description: result.description.isNotEmpty ? result.description : null);
      ref.invalidate(departmentsListProvider);
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Department created.')));
    } on ApiException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final departmentsAsync = ref.watch(departmentsListProvider);

    final graph = ref.watch(peopleGraphProvider).valueOrNull;
    final grid = ref.watch(collectionViewProvider('departments')) == CollectionView.grid;
    return Padding(
      padding: embedded ? EdgeInsets.zero : context.ui.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('DEPARTMENTS', style: Theme.of(context).textTheme.labelSmall),
              const Spacer(),
              const CollectionViewToggle(page: 'departments'),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () => _create(context, ref),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add department'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: departmentsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => ErrorState(
                message: error is ApiException ? error.message : '$error',
                onRetry: () => ref.invalidate(departmentsListProvider),
              ),
              data: (rows) {
                if (rows.isEmpty) return const EmptyState(message: 'No departments configured.');
                ({int users, int records})? stats(int id) {
                  final d = graph?.departments.where((x) => x.id == id).firstOrNull;
                  return d == null ? null : (users: d.userCount, records: d.documentCount);
                }
                if (grid) {
                  final tokens = context.tokens;
                  return EntityGrid(
                    tileHeight: 150,
                    children: [
                      for (final d in rows)
                        EntityCard(
                          leading: Icon(Icons.apartment_outlined, color: tokens.ok),
                          title: d.name,
                          subtitle: d.description,
                          accent: d.isActive ? tokens.ok : tokens.ink3,
                          badges: [
                            TagChip(d.isActive ? 'Active' : 'Inactive', color: d.isActive ? tokens.ok : tokens.ink3),
                            if (stats(d.id) case final s?) ...[TagChip('${s.users} people', icon: Icons.person_outline), TagChip('${s.records} records', icon: Icons.description_outlined)],
                          ],
                          onTap: () => context.go(departmentRecordsLink(d)),
                          actions: [_DepartmentCard(row: d).menu(context, ref)],
                        ),
                    ],
                  );
                }
                return ListView.separated(
                  itemCount: rows.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => _DepartmentCard(row: rows[i], stats: stats(rows[i].id)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DepartmentCard extends ConsumerWidget {
  const _DepartmentCard({required this.row, this.stats});

  final DepartmentRow row;
  final ({int users, int records})? stats;

  Widget menu(BuildContext context, WidgetRef ref) => PopupMenuButton<String>(
    tooltip: 'Actions',
    icon: const Icon(Icons.more_vert, size: 18),
    onSelected: (v) => v == 'edit' ? _edit(context, ref) : _delete(context, ref),
    itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit')), PopupMenuItem(value: 'delete', child: Text('Delete'))],
  );

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<({String name, String description, bool isActive})>(
      context: context,
      builder: (_) => EditDepartmentDialog(department: row),
    );
    if (result == null) return;

    try {
      await ref.read(departmentsApiProvider).update(row.id, name: result.name, description: result.description, isActive: result.isActive);
      ref.invalidate(departmentsListProvider);
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Department updated.')));
    } on ApiException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete ${row.name}?',
      body: 'Refused if any users or folders are still assigned to this department.',
      okLabel: 'Delete',
      danger: true,
    );
    if (confirmed == null) return;

    try {
      await ref.read(departmentsApiProvider).delete(row.id);
      ref.invalidate(departmentsListProvider);
      if (context.mounted) await ResultDialog.showSuccess(context, 'Department deleted.');
    } on ApiException catch (e) {
      if (context.mounted) await ResultDialog.showError(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    return Container(clipBehavior: context.ui.cardClip, 
      decoration: BoxDecoration(borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line), color: tokens.surf),
      padding: const EdgeInsets.all(13),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(row.name, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 8),
                    StatusChip(row.isActive ? 'Active' : 'Inactive', tone: row.isActive ? StatusTone.ok : StatusTone.plain),
                  ],
                ),
                if (row.description != null) ...[
                  const SizedBox(height: 4),
                  Text(row.description!, style: TextStyle(fontSize: 12, color: tokens.ink2)),
                ],
                if (stats != null) ...[
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, children: [TagChip('${stats!.users} people', icon: Icons.person_outline), TagChip('${stats!.records} records', icon: Icons.description_outlined)]),
                ],
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: () => context.go(departmentRecordsLink(row)),
            icon: const Icon(Icons.folder_open_outlined, size: 16),
            label: const Text('Records'),
          ),
          const SizedBox(width: 8),
          OutlinedButton(onPressed: () => _edit(context, ref), child: const Text('Edit')),
          const SizedBox(width: 8),
          OutlinedButton(onPressed: () => _delete(context, ref), child: const Text('Delete')),
        ],
      ),
    );
  }
}
