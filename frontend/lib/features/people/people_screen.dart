import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/pspf_tokens.dart';
import '../../core/theme/ui_config.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/stat_grid.dart';
import '../departments/presentation/departments_screen.dart';
import '../users/presentation/users_screen.dart';
import '../users/providers/users_providers.dart';
import 'people_graph.dart';
import 'relationship_map.dart';

const _kPeopleTabs = ['users', 'groups', 'departments', 'map'];

/// People & Organisation: users, groups and departments are one module —
/// one permission (people), one page — plus a relationship map of how
/// they (and clients) connect. /people?tab=users|groups|departments|map;
/// the old /users and /departments links open the matching tab.
class PeopleScreen extends ConsumerStatefulWidget {
  const PeopleScreen({super.key, this.initialTab});

  final String? initialTab;

  @override
  ConsumerState<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends ConsumerState<PeopleScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: _tabsList.length, vsync: this, initialIndex: _indexOf(widget.initialTab));

  static const _tabsList = _kPeopleTabs;

  static int _indexOf(String? tab) => tab == null ? 0 : (_tabsList.indexOf(tab).clamp(0, _tabsList.length - 1));

  @override
  void didUpdateWidget(PeopleScreen old) {
    super.didUpdateWidget(old);
    if (old.initialTab != widget.initialTab) _tabs.index = _indexOf(widget.initialTab);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final graphAsync = ref.watch(peopleGraphProvider);
    final graph = graphAsync.valueOrNull;
    final groups = ref.watch(groupsListProvider).valueOrNull;

    String n(int? v) => v == null ? '…' : '$v';
    final users = graph?.users;
    void go(String tab) => _tabs.animateTo(_indexOf(tab));

    return Padding(
      padding: context.ui.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('People & Organisation', style: Theme.of(context).textTheme.titleLarge),
          Text('Users, groups and departments in one place — and how they connect to records and clients', style: TextStyle(fontSize: 12, color: tokens.ink2)),
          const SizedBox(height: 12),
          StatGrid(
            items: [
              StatItem(Icons.person_outline, 'Users', n(users?.length), onTap: () => go('users')),
              StatItem(Icons.check_circle_outline, 'Active', n(users?.where((u) => u.isActive).length), color: tokens.ok),
              StatItem(Icons.person_off_outlined, 'No department', n(users?.where((u) => u.departmentId == null).length), color: tokens.warn, onTap: () => go('users')),
              StatItem(Icons.groups_outlined, 'Groups', n(groups?.length ?? graph?.groups.length), color: tokens.acc2, onTap: () => go('groups')),
              StatItem(Icons.apartment_outlined, 'Departments', n(graph?.departments.length), color: tokens.ok, onTap: () => go('departments')),
              StatItem(Icons.badge_outlined, 'Roles', n(graph?.roles.length)),
              StatItem(Icons.hub_outlined, 'Connections', graph == null ? '…' : '${_connections(graph)}', onTap: () => go('map')),
            ],
          ),
          const SizedBox(height: 8),
          TabBar(
            controller: _tabs,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: const [
              Tab(icon: Icon(Icons.person_outline, size: 18), text: 'Users'),
              Tab(icon: Icon(Icons.groups_outlined, size: 18), text: 'Groups'),
              Tab(icon: Icon(Icons.apartment_outlined, size: 18), text: 'Departments'),
              Tab(icon: Icon(Icons.hub_outlined, size: 18), text: 'Relationship map'),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                const UsersTab(),
                const GroupsTab(),
                const DepartmentsScreen(embedded: true),
                graphAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => ErrorState(message: e is ApiException ? e.message : '$e', onRetry: () => ref.invalidate(peopleGraphProvider)),
                  data: (g) => g.users.isEmpty && g.departments.isEmpty ? const EmptyState(message: 'Nothing to map yet.') : RelationshipMap(graph: g),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static int _connections(PeopleGraph g) =>
      g.groups.fold<int>(0, (s, x) => s + x.memberIds.length) +
      g.users.where((u) => u.departmentId != null).length +
      g.clients.where((c) => c.departmentId != null).length +
      g.clients.where((c) => c.accountManagerId != null).length;
}

/// Old links (/users, /departments) land on the matching tab.
String peopleTabFor(GoRouterState state) => state.uri.queryParameters['tab'] ?? switch (state.uri.path) {
  '/departments' => 'departments',
  _ => 'users',
};
