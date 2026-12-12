import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../api/api_providers.dart';
import '../auth/auth_providers.dart';

/// What the signed-in user may do, from GET /api/settings/my-access
/// (backend access.service summary). The app uses it to hide menus and
/// buttons; the server still checks every call, so a stale copy can only
/// hide or show a button, never grant anything.
class ModuleAccess {
  const ModuleAccess({
    this.view = false,
    this.create = false,
    this.edit = false,
    this.delete = false,
    this.export = false,
    this.configure = false,
    this.enabled = true,
  });

  factory ModuleAccess.fromJson(Map<String, dynamic> j) => ModuleAccess(
    view: j['view'] == true,
    create: j['create'] == true,
    edit: j['edit'] == true,
    delete: j['delete'] == true,
    export: j['export'] == true,
    configure: j['configure'] == true,
    enabled: j['enabled'] != false,
  );

  final bool view;
  final bool create;
  final bool edit;
  final bool delete;
  final bool export;
  final bool configure;

  /// False when the company has turned the module off (feature flag).
  final bool enabled;

  bool can(String action) =>
      enabled &&
      switch (action) {
        'view' => view,
        'create' => create,
        'edit' => edit,
        'delete' => delete,
        'export' => export,
        'configure' => configure,
        _ => false,
      };
}

class AccessSummary {
  const AccessSummary({required this.role, required this.dataScope, required this.configScope, required this.modules, required this.disabledModules});

  /// Before /my-access answers (or on an older server): everything visible,
  /// the server decides on use — exactly how the app behaved before.
  static const permissive = AccessSummary(role: '', dataScope: 'company', configScope: 'company', modules: {}, disabledModules: {});

  factory AccessSummary.fromJson(Map<String, dynamic> j) => AccessSummary(
    role: '${j['role'] ?? ''}',
    dataScope: '${j['dataScope'] ?? 'company'}',
    configScope: '${j['configScope'] ?? 'none'}',
    modules: {
      for (final e in ((j['modules'] as Map?) ?? const {}).entries) '${e.key}': ModuleAccess.fromJson(Map<String, dynamic>.from(e.value as Map)),
    },
    disabledModules: {for (final m in (j['disabledModules'] as List? ?? const [])) '$m'},
  );

  final String role;
  final String dataScope;
  final String configScope;
  final Map<String, ModuleAccess> modules;
  final Set<String> disabledModules;

  static const _aliases = {'users': 'people', 'departments': 'people'};

  bool isEnabled(String module) => !disabledModules.contains(_aliases[module] ?? module);

  /// May the user do [action] in [module]? Unknown modules (not in the
  /// matrix) are left to the server.
  bool can(String module, [String action = 'view']) {
    // 'upload' mirrors the server's requireUploadAccess: Capture & Scan when
    // that module is on, otherwise Repository create — so turning scanning
    // off never turns off uploading.
    if (module == 'upload') return isEnabled('capture') ? can('capture', 'create') : can('repository', 'create');
    if (!isEnabled(module)) return false;
    final m = modules[_aliases[module] ?? module] ?? modules[module];
    if (m == null) return modules.isEmpty || !_matrixModules.contains(module);
    return m.can(action);
  }

  static const _matrixModules = {
    'repository', 'viewer', 'versions', 'capture', 'indexing', 'clients', 'comments', 'approvals', 'workflow',
    'retention', 'audit', 'reports', 'permissions', 'people', 'users', 'departments', 'integrations', 'settings', 'backup',
  };
}

/// Matrix metadata: modules (key/label/group), actions, capabilities and
/// scopes — one source of truth with the server (GET /permissions/matrix/meta).
class AccessMeta {
  const AccessMeta({
    required this.modules,
    required this.actions,
    required this.toggleable,
    required this.capabilities,
    required this.levelCapabilities,
    required this.dataScopes,
    required this.configScopes,
  });

  factory AccessMeta.fromJson(Map<String, dynamic> j) => AccessMeta(
    modules: [
      for (final m in (j['modules'] as List? ?? const []))
        (key: '${(m as Map)['key']}', label: '${m['label']}', group: '${m['group']}'),
    ],
    actions: [for (final a in (j['actions'] as List? ?? const [])) '$a'],
    toggleable: {for (final a in (j['toggleableModules'] as List? ?? const [])) '$a'},
    capabilities: [for (final a in (j['capabilities'] as List? ?? const [])) '$a'],
    levelCapabilities: {
      for (final e in ((j['levelCapabilities'] as Map?) ?? const {}).entries) '${e.key}': [for (final c in e.value as List) '$c'],
    },
    dataScopes: [for (final a in (j['dataScopes'] as List? ?? const [])) '$a'],
    configScopes: [for (final a in (j['configScopes'] as List? ?? const [])) '$a'],
  );

  final List<({String key, String label, String group})> modules;
  final List<String> actions;
  final Set<String> toggleable;
  final List<String> capabilities;
  final Map<String, List<String>> levelCapabilities;
  final List<String> dataScopes;
  final List<String> configScopes;
}

/// A module's on/off state for the company (Settings → Feature flags).
class FeatureFlag {
  const FeatureFlag({required this.key, required this.label, required this.group, required this.toggleable, required this.enabled});

  factory FeatureFlag.fromJson(Map<String, dynamic> j) => FeatureFlag(
    key: '${j['key']}',
    label: '${j['label']}',
    group: '${j['group'] ?? ''}',
    toggleable: j['toggleable'] == true,
    enabled: j['enabled'] != false,
  );

  final String key;
  final String label;
  final String group;
  final bool toggleable;
  final bool enabled;
}

/// Human labels shared by the access screens.
const kCapabilityLabels = <String, (String, String)>{
  'view': ('View (visible)', 'Sees it in lists and search, and its metadata'),
  'preview': ('Preview', 'Open the file in the viewer'),
  'download': ('Download', 'Save a copy of the file'),
  'print': ('Print', 'Print from the viewer'),
  'comment': ('Comment', 'Take part in the discussion'),
  'edit': ('Edit metadata', 'Change title, type, links…'),
  'upload_version': ('New versions', 'Upload a new version'),
  'move': ('Move', 'Move between folders'),
  'delete': ('Delete', 'Send to the recycle bin'),
  'share': ('Share links', 'Create public share links'),
  'approve': ('Approve', 'Decide workflow steps'),
  'manage_access': ('Manage access', 'Grant and revoke access'),
};

const kActionLabels = <String, String>{
  'view': 'View',
  'create': 'Create',
  'edit': 'Edit',
  'delete': 'Delete',
  'export': 'Export / download',
  'configure': 'Configure',
};

const kDataScopeLabels = <String, (String, String)>{
  'own': ('Own records', 'Only records they own or registered'),
  'department': ('Department', 'Their department\'s records, plus their own'),
  'company': ('Whole organisation', 'Every record (still subject to folder/document access)'),
};

const kConfigScopeLabels = <String, (String, String)>{
  'none': ('No configuration', 'Cannot change people or departments'),
  'own_department': ('Own department', 'Manage people in their own department only'),
  'company': ('Whole organisation', 'Manage every department, user and group'),
};

class AccessApi {
  AccessApi(this._client);

  final ApiClient _client;

  Future<AccessSummary> myAccess() async {
    final r = await _client.get('/api/settings/my-access', silent403: true);
    return _client.unwrap(r, (d) => AccessSummary.fromJson(Map<String, dynamic>.from(d as Map)));
  }

  Future<AccessMeta> meta() async {
    final r = await _client.get('/api/permissions/matrix/meta', silent403: true);
    return _client.unwrap(r, (d) => AccessMeta.fromJson(Map<String, dynamic>.from(d as Map)));
  }

  Future<List<FeatureFlag>> features() async {
    final r = await _client.get('/api/settings/features', silent403: true);
    return _client.unwrapList(r, FeatureFlag.fromJson);
  }

  Future<void> setFeature(String module, bool enabled) async {
    final r = await _client.put('/api/settings/features', data: {'module': module, 'enabled': enabled});
    _client.unwrap(r, (_) => null);
  }

  Future<void> updateMatrixCell({required int roleId, required String module, required Map<String, bool> actions}) async {
    String camel(String a) => 'can${a[0].toUpperCase()}${a.substring(1)}';
    final r = await _client.put('/api/permissions/matrix', data: {'roleId': roleId, 'module': module, for (final e in actions.entries) camel(e.key): e.value});
    _client.unwrap(r, (_) => null);
  }

  Future<void> updateRoleScopes(int roleId, {String? dataScope, String? configScope}) async {
    final r = await _client.put('/api/roles/$roleId', data: {'dataScope': ?dataScope, 'configScope': ?configScope});
    _client.unwrap(r, (_) => null);
  }
}

final accessApiProvider = Provider<AccessApi>((ref) => AccessApi(ref.watch(apiClientProvider)));

/// Re-fetched whenever the signed-in user changes.
final myAccessProvider = FutureProvider<AccessSummary>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return AccessSummary.permissive;
  try {
    return await ref.watch(accessApiProvider).myAccess();
  } catch (_) {
    return AccessSummary.permissive;
  }
});

/// The current summary, permissive while loading — for synchronous checks
/// in build methods (`ref.watch(accessProvider).can('clients', 'create')`).
final accessProvider = Provider<AccessSummary>((ref) => ref.watch(myAccessProvider).valueOrNull ?? AccessSummary.permissive);

final accessMetaProvider = FutureProvider<AccessMeta>((ref) => ref.watch(accessApiProvider).meta());

final featureFlagsProvider = FutureProvider.autoDispose<List<FeatureFlag>>((ref) => ref.watch(accessApiProvider).features());
