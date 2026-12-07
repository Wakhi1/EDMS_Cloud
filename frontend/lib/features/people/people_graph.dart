import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_providers.dart';

int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
int? _n(dynamic v) => v == null ? null : (v is num ? v.toInt() : int.tryParse('$v'));
bool _b(dynamic v) => v == true || (v is num && v != 0);

class GraphDepartment {
  GraphDepartment(Map<String, dynamic> j)
    : id = _i(j['id']),
      name = '${j['name']}',
      description = j['description'] as String?,
      isActive = _b(j['is_active']),
      documentCount = _i(j['document_count']),
      userCount = _i(j['user_count']);
  final int id;
  final String name;
  final String? description;
  final bool isActive;
  final int documentCount;
  final int userCount;
}

class GraphUser {
  GraphUser(Map<String, dynamic> j)
    : id = _i(j['id']),
      name = '${j['full_name']}',
      email = '${j['email'] ?? ''}',
      departmentId = _n(j['department_id']),
      roleId = _n(j['role_id']),
      isActive = _b(j['is_active']),
      documentCount = _i(j['document_count']),
      groupIds = [for (final g in (j['group_ids'] as List? ?? const [])) _i(g)];
  final int id;
  final String name;
  final String email;
  final int? departmentId;
  final int? roleId;
  final bool isActive;
  final int documentCount;
  final List<int> groupIds;
}

class GraphGroup {
  GraphGroup(Map<String, dynamic> j)
    : id = _i(j['id']),
      name = '${j['name']}',
      description = j['description'] as String?,
      memberIds = [for (final m in (j['member_ids'] as List? ?? const [])) _i(m)];
  final int id;
  final String name;
  final String? description;
  final List<int> memberIds;
}

class GraphRole {
  GraphRole(Map<String, dynamic> j)
    : id = _i(j['id']),
      name = '${j['name']}',
      dataScope = '${j['data_scope'] ?? 'company'}',
      configScope = '${j['config_scope'] ?? 'none'}';
  final int id;
  final String name;
  final String dataScope;
  final String configScope;
}

class GraphClient {
  GraphClient(Map<String, dynamic> j)
    : id = _i(j['id']),
      name = '${j['name']}',
      status = '${j['status'] ?? 'active'}',
      departmentId = _n(j['department_id']),
      accountManagerId = _n(j['account_manager_id']),
      documentCount = _i(j['document_count']);
  final int id;
  final String name;
  final String status;
  final int? departmentId;
  final int? accountManagerId;
  final int documentCount;
}

/// Everything the People module and the relationship map draw, in one
/// request (GET /api/people/graph). Record counts respect the caller's
/// data scope.
class PeopleGraph {
  PeopleGraph(Map<String, dynamic> j)
    : departments = [for (final d in (j['departments'] as List? ?? const [])) GraphDepartment(d as Map<String, dynamic>)],
      users = [for (final u in (j['users'] as List? ?? const [])) GraphUser(u as Map<String, dynamic>)],
      groups = [for (final g in (j['groups'] as List? ?? const [])) GraphGroup(g as Map<String, dynamic>)],
      roles = [for (final r in (j['roles'] as List? ?? const [])) GraphRole(r as Map<String, dynamic>)],
      clients = [for (final c in (j['clients'] as List? ?? const [])) GraphClient(c as Map<String, dynamic>)];

  final List<GraphDepartment> departments;
  final List<GraphUser> users;
  final List<GraphGroup> groups;
  final List<GraphRole> roles;
  final List<GraphClient> clients;

  String roleName(int? id) => roles.where((r) => r.id == id).firstOrNull?.name ?? '—';
  String departmentName(int? id) => departments.where((d) => d.id == id).firstOrNull?.name ?? 'No department';
}

final peopleGraphProvider = FutureProvider.autoDispose<PeopleGraph>((ref) async {
  final client = ref.watch(apiClientProvider);
  final r = await client.get('/api/people/graph');
  return client.unwrap(r, (d) => PeopleGraph(d as Map<String, dynamic>));
});
