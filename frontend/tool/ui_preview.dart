// UI preview harness — the real app wired to an in-memory fake API, for
// checking layouts visually (light/dark, presets, narrow widths) without a
// backend, a licence or production data.
//
//   flutter build web -t tool/ui_preview.dart --release -o build/ui_preview
//   (then serve build/ui_preview with any static file server)
//
// Every request is logged to the browser console as "[fake-api] GET /path".
// Unknown GETs answer with an empty list, so a page that needs a fixture
// shows its empty state instead of crashing.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pspf_edms_app/app.dart';
import 'package:pspf_edms_app/core/api/api_client.dart';
import 'package:pspf_edms_app/core/api/api_providers.dart';
import 'package:pspf_edms_app/core/auth/auth_providers.dart';
import 'package:pspf_edms_app/core/auth/auth_state.dart';
import 'package:pspf_edms_app/core/auth/models/app_user.dart';
import 'package:pspf_edms_app/core/theme/ui_config.dart';

const _user = AppUser(id: 1, fullName: 'Preview Administrator', email: 'preview@example.test', role: 'System Administrator', roleId: 5, mfaSatisfied: true);

void main() {
  runApp(ProviderScope(
    overrides: [
      apiClientProvider.overrideWith((ref) {
        final client = ApiClient();
        client.dio.httpClientAdapter = _FakeApi();
        return client;
      }),
      authControllerProvider.overrideWith(_PreviewAuth.new),
    ],
    child: const PspfEdmsApp(),
  ));
}

class _PreviewAuth extends AuthController {
  @override
  Future<LoginState> build() async => const LoginState.authenticated(user: _user);
}

class _FakeApi implements HttpClientAdapter {
  // ?offline=1: the "server" becomes unreachable 8 s after start, to
  // preview the offline banner and cached-data fallback.
  final _offlineAt = Uri.base.queryParameters['offline'] == '1' ? DateTime.now().add(const Duration(seconds: 8)) : null;

  // ?theme=dark|light, ?preset=carbonCompact|soft|classic and ?brand=F2C200
  // (brand colour hex) in the URL
  // pick the starting appearance.
  final _prefs = <String, dynamic>{
    'theme_mode': Uri.base.queryParameters['theme'] ?? 'light',
    'density': 'comfortable',
    'ui_config': Uri.base.queryParameters['preset'] == null ? null : jsonEncode(const UiConfig().withPreset(Uri.base.queryParameters['preset']!).toJson()),
  };

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final path = options.uri.path;
    final method = options.method;
    debugPrint('[fake-api] $method $path${options.uri.query.isEmpty ? '' : '?${options.uri.query}'}');
    await Future<void>.delayed(const Duration(milliseconds: 60));
    if (_offlineAt != null && DateTime.now().isAfter(_offlineAt)) {
      throw DioException.connectionError(requestOptions: options, reason: 'preview: offline');
    }

    if (method != 'GET') {
      if (path == '/api/settings/me/preferences' && options.data is Map) {
        final body = (options.data as Map).cast<String, dynamic>();
        if (body['themeMode'] != null) _prefs['theme_mode'] = body['themeMode'];
        if (body['density'] != null) _prefs['density'] = body['density'];
        if (body['uiConfig'] != null) _prefs['ui_config'] = jsonEncode(body['uiConfig']);
      }
      return _ok(path.endsWith('/bulk/retention-class') ? {'updated': 2, 'skipped': [], 'missing': []} : null);
    }
    final data = _fixtures(path);
    return _ok(data);
  }

  Object? _fixtures(String path) {
    if (RegExp(r'^/api/documents/\d+/comments$').hasMatch(path)) return _comments;
    final doc = RegExp(r'^/api/documents/(\d+)$').firstMatch(path);
    if (doc != null) return _documentRows().firstWhere((d) => d['id'] == int.parse(doc.group(1)!), orElse: () => _documentRows().first);
    switch (path) {
      case '/health':
        return {'status': 'ok'};
      case '/api/auth/me':
      case '/api/users/me':
        return {'id': 1, 'fullName': _user.fullName, 'email': _user.email, 'role': _user.role, 'roleId': 5, 'mfaSatisfied': true};
      case '/api/license/status':
        return {'active': true, 'licenseType': 'subscription', 'expiresAt': '2027-12-31'};
      case '/api/branding':
        return {'companyCode': 'PREVIEW', 'name': 'Preview Company', 'hasLogo': false, 'hasFavicon': false, 'theme': {if (Uri.base.queryParameters['brand'] != null) 'primary': '#${Uri.base.queryParameters['brand']}'}};
      case '/api/settings/deployment-access':
        return {'homeCompany': true, 'canManage': true};
      case '/api/dashboard/summary':
        return _dashboardSummary;
      case '/api/dashboard/insights':
        return _dashboardInsights();
      case '/api/settings/me/preferences':
        return _prefs;
      case '/api/folders':
        return [
          {'id': 1, 'parent_id': null, 'name': 'Member Records', 'path': '/Member Records', 'retention_class_id': 1, 'retention_class_name': 'Member file'},
          {'id': 2, 'parent_id': 1, 'name': 'Contribution Statements', 'path': '/Member Records/Contribution Statements'},
          {'id': 3, 'parent_id': null, 'name': 'Finance', 'path': '/Finance'},
          {'id': 4, 'parent_id': 3, 'name': 'Payment Vouchers with a deliberately long folder name', 'path': '/Finance/Payment Vouchers with a deliberately long folder name'},
        ];
      case '/api/documents':
        return _documentRows();
      case '/api/settings/my-access':
        return {
          'role': 'System Administrator', 'dataScope': 'company', 'configScope': 'company', 'disabledModules': ['integrations'],
          'modules': {for (final m in _modules) m.$1: {'view': true, 'create': true, 'edit': true, 'delete': true, 'export': true, 'configure': true, 'enabled': m.$1 != 'integrations'}},
        };
      case '/api/permissions/matrix/meta':
        return {
          'modules': [for (final m in _modules) {'key': m.$1, 'label': m.$2, 'group': m.$3}],
          'actions': ['view', 'create', 'edit', 'delete', 'export', 'configure'],
          'toggleableModules': ['clients', 'capture', 'workflow', 'sharing', 'integrations', 'comments'],
          'capabilities': ['view', 'preview', 'download', 'print', 'comment', 'edit', 'upload_version', 'delete', 'share', 'approve', 'manage_access'],
          'levelCapabilities': {
            'view': ['view', 'preview', 'download', 'print'],
            'comment': ['view', 'preview', 'download', 'print', 'comment'],
            'edit': ['view', 'preview', 'download', 'print', 'comment', 'edit', 'upload_version'],
          },
          'dataScopes': ['own', 'department', 'company'],
          'configScopes': ['none', 'own_department', 'company'],
        };
      case '/api/permissions/matrix/all':
        return [
          for (final r in [5, 6])
            for (final m in _modules)
              {'role_id': r, 'module': m.$1, 'role_name': r == 5 ? 'System Administrator' : 'Records Officer', 'can_view': 1, 'can_edit': r == 5 ? 1 : 0, 'can_create': r == 5 || m.$1 == 'repository' ? 1 : 0, 'can_delete': r == 5 ? 1 : 0, 'can_export': r == 5 ? 1 : 0, 'can_configure': r == 5 ? 1 : 0},
        ];
      case '/api/settings/features':
        return [for (final m in _modules) {'key': m.$1, 'label': m.$2, 'group': m.$3, 'toggleable': const ['clients', 'capture', 'workflow', 'sharing', 'integrations', 'comments'].contains(m.$1), 'enabled': m.$1 != 'integrations'}];
      case '/api/roles':
        return [
          {'id': 5, 'name': 'System Administrator', 'description': 'Full control', 'mfa_required': 1, 'is_system_role': 1, 'data_scope': 'company', 'config_scope': 'company', 'user_count': 2},
          {'id': 6, 'name': 'Records Officer', 'description': 'Captures and files records', 'mfa_required': 0, 'is_system_role': 0, 'data_scope': 'department', 'config_scope': 'none', 'user_count': 4},
          {'id': 7, 'name': 'Auditor', 'description': 'Read-only oversight', 'mfa_required': 1, 'is_system_role': 0, 'data_scope': 'own', 'config_scope': 'own_department', 'user_count': 1},
        ];
      case '/api/users':
        return [
          for (final u in _people)
            {'id': u.$1, 'full_name': u.$2, 'email': '${u.$2.split(' ').first.toLowerCase()}@example.test', 'is_active': 1, 'is_locked': 0, 'mfa_enabled': u.$1.isOdd ? 1 : 0, 'role_id': u.$3, 'role_name': u.$3 == 5 ? 'System Administrator' : u.$3 == 6 ? 'Records Officer' : 'Auditor', 'department_id': u.$4, 'department_name': u.$4 == null ? null : _depts[u.$4! - 1]},
        ];
      case '/api/users/groups/all':
        return [
          {'id': 1, 'name': 'Claims team', 'description': 'Processes pension claims', 'members': [for (final u in _people.take(3)) {'id': u.$1, 'full_name': u.$2}]},
          {'id': 2, 'name': 'Finance approvers', 'description': 'Signs off payment vouchers', 'members': [for (final u in _people.skip(3)) {'id': u.$1, 'full_name': u.$2}]},
        ];
      case '/api/departments':
        return [for (var i = 0; i < _depts.length; i++) {'id': i + 1, 'name': _depts[i], 'description': 'The ${_depts[i]} department', 'is_active': 1}];
      case '/api/clients':
        return [
          {'id': 1, 'name': 'Acme Holdings', 'client_code': 'ACM-001', 'client_type': 'organisation', 'contact_person': 'Lindiwe Zulu', 'email': 'records@acme.test', 'industry': 'Mining', 'status': 'active', 'department_id': 1, 'department_name': 'Benefits', 'account_manager_id': 2, 'account_manager_name': 'Thandeka Nkosi', 'document_count': 12, 'last_activity_at': '2026-12-03T10:00:00Z'},
          {'id': 2, 'name': 'Umbutfo Traders', 'client_code': 'UMB-014', 'client_type': 'organisation', 'contact_person': 'Musa Dube', 'industry': 'Retail', 'status': 'active', 'department_id': 2, 'department_name': 'Finance', 'document_count': 4},
          {'id': 3, 'name': 'Nomsa Shabangu', 'client_type': 'individual', 'status': 'prospect', 'document_count': 0},
        ];
      case '/api/people/graph':
        return {
          'departments': [for (var i = 0; i < _depts.length; i++) {'id': i + 1, 'name': _depts[i], 'is_active': 1, 'document_count': 10 - i * 3, 'user_count': _people.where((u) => u.$4 == i + 1).length}],
          'users': [for (final u in _people) {'id': u.$1, 'full_name': u.$2, 'department_id': u.$4, 'role_id': u.$3, 'is_active': 1, 'document_count': u.$1 * 2, 'group_ids': [if (u.$1 <= 3) 1, if (u.$1 > 3) 2]}],
          'groups': [{'id': 1, 'name': 'Claims team', 'member_ids': [1, 2, 3]}, {'id': 2, 'name': 'Finance approvers', 'member_ids': [4, 5]}],
          'roles': [{'id': 5, 'name': 'System Administrator', 'data_scope': 'company', 'config_scope': 'company'}, {'id': 6, 'name': 'Records Officer', 'data_scope': 'department', 'config_scope': 'none'}, {'id': 7, 'name': 'Auditor', 'data_scope': 'own', 'config_scope': 'own_department'}],
          'clients': [{'id': 1, 'name': 'Acme Holdings', 'status': 'active', 'department_id': 1, 'account_manager_id': 2, 'document_count': 12}, {'id': 2, 'name': 'Umbutfo Traders', 'status': 'active', 'department_id': 2, 'document_count': 4}],
        };
      case '/api/retention/classes':
        return [
          {'id': 1, 'code': 'MBR-01', 'name': 'Member file', 'retention_years': 10, 'trigger_event': 'member exit', 'disposal_action': 'destroy', 'requires_records_manager_approval': 1},
          {'id': 2, 'code': 'FIN-07', 'name': 'Financial records', 'retention_years': 7, 'trigger_event': null, 'disposal_action': 'archive', 'requires_records_manager_approval': 0},
        ];
      case '/api/notifications':
        return [
          {'id': 1, 'title': 'Approval requested', 'message': 'PV-2026-7673 is waiting for your approval', 'is_read': 0, 'created_at': '2026-12-05T08:00:00Z', 'type': 'approval'},
        ];
      default:
        return const [];
    }
  }

  static ResponseBody _ok(Object? data) => ResponseBody.fromString(
        jsonEncode({'success': true, 'message': 'OK', 'data': data}),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _dashboardInsights() => {
  
  'generatedAt': DateTime.now().toIso8601String(),
  'access': {'records': true, 'workflow': true, 'governance': true, 'capture': true, 'team': true},
  'kpis': {
    'totalRecords': 22, 'liveRecords': 16, 'capturedLast30': 4, 'capturedPrev30': 3, 'capturedChangePct': 33.3,
    'pendingApproval': 3, 'declaredFinal': 0, 'pages': 48, 'bytes': 5421762, 'daysSinceLastCapture': 2,
  },
  'trend': [
    for (var m = 1; m <= 12; m++) {'month': '2026-${m.toString().padLeft(2, '0')}', 'captured': (m * 7) % 23, 'approved': m % 5, 'rejected': m % 2},
  ],
  'workflow': {
    'decisions': 8, 'approved': 6, 'rejected': 2, 'approvalRatePct': 75, 'avgDecisionHours': 5.5, 'avgDecisionHoursPrev': 8.0,
    'turnaroundWindow': 'last 90 days', 'activeWorkflows': 3, 'completedWorkflows': 6,
    'bottlenecks': [
      {'step': 'Manager review with a deliberately long step name', 'workflow': 'Claim Approval', 'pending': 3, 'avgAgeDays': 87.2, 'oldestDays': 87, 'overSla': 3},
      {'step': 'Finance sign-off', 'workflow': 'Payment voucher', 'pending': 1, 'avgAgeDays': 2, 'oldestDays': 2, 'overSla': 0},
    ],
  },
  'governance': {
    'liveRecords': 16, 'healthScore': 29,
    'coverage': [
      {'key': 'retention', 'label': 'Retention class assigned', 'pct': 5.9, 'count': 1},
      {'key': 'searchable', 'label': 'Text searchable (OCR / text layer)', 'pct': 88.2, 'count': 15},
      {'key': 'department', 'label': 'Department recorded', 'pct': 11.8, 'count': 2},
      {'key': 'member', 'label': 'Member number captured', 'pct': 11.8, 'count': 2},
    ],
    'staleDrafts': 13, 'overdueDisposal': 2, 'dueForDisposal30': 1,
  },
  'myWork': {
    'drafts': 3, 'inApproval': 1, 'rejected': 1, 'added30': 2, 'approvalsWaiting': 2, 'oldestApprovalDays': 9,
    'recent': [
      {'id': 1, 'recordNo': 'PV-2026-7673', 'title': 'Payment voucher for a member with a very long descriptive title', 'status': 'draft', 'updatedAt': '2026-11-01T10:00:00Z'},
      {'id': 2, 'recordNo': 'CS-2026-0386', 'title': 'Contribution statement', 'status': 'pending_approval', 'updatedAt': '2026-10-01T10:00:00Z'},
    ],
  },
  'team': {
    'topUsers': [
      {'name': 'Celimpihlo Dlamini', 'role': 'System Administrator', 'actions': 42, 'created': 10, 'decisions': 4, 'lastActiveAt': '2026-11-09T10:00:00Z'},
      {'name': 'Test Officer', 'role': 'Records Officer', 'actions': 12, 'created': 9, 'decisions': 0, 'lastActiveAt': null},
    ],
    'accessDenials7': 6, 'lockedAccounts': 1, 'activeUsers30': 2, 'activeAccounts': 9,
  },
  'capture': {'items30': 10, 'failed30': 2, 'duplicates30': 1, 'connectorsInError': ['Watched Folder']},
  'attention': [
    {'severity': 'critical', 'title': '3 approvals past SLA', 'detail': 'Slowest step: Manager review (Claim Approval)', 'route': '/approvals'},
    {'severity': 'warning', 'title': '16 records without a retention class', 'detail': '5.9% coverage — these will never be scheduled for disposal', 'route': '/retention'},
    {'severity': 'info', 'title': '13 drafts untouched for 14+ days', 'detail': 'Finalise, route for approval or remove', 'route': '/repository'},
  ],
};

final _dashboardSummary = {
  'access': {'documents': true, 'folders': true, 'storage': true},
  'documents': {
    'total': 22, 'live': 16, 'mine': 3, 'createdThisMonth': 0,
    'byStatus': [
      {'status': 'draft', 'total': 13}, {'status': 'pending_approval', 'total': 3}, {'status': 'approved', 'total': 1},
      {'status': 'rejected', 'total': 0}, {'status': 'declared_final', 'total': 0}, {'status': 'archived', 'total': 0}, {'status': 'disposed', 'total': 6},
    ],
    'byType': [{'label': 'Contribution Statement', 'total': 9}, {'label': 'Payment Voucher', 'total': 5}, {'label': 'Pension Claim', 'total': 2}],
    'fileCount': 30, 'currentFileCount': 16, 'pageCount': 48, 'pagesEstimated': false, 'uncountedFiles': 0, 'currentBytes': 5421762,
  },
  'folders': {'total': 4, 'topLevel': 3, 'empty': 1},
  'storage': {
    'usedBytes': 6505677, 'objectCount': 30, 'capacityBytes': 107374182400,
    'locations': [
      {'provider': 'local', 'name': 'Local disk', 'status': 'connected', 'active': true, 'usedBytes': 6505677, 'objectCount': 30, 'capacityBytes': 500107862016},
      {'provider': 'aws_s3', 'name': 'AWS S3', 'status': 'error', 'active': false, 'usedBytes': 0, 'objectCount': 0, 'capacityBytes': 0},
    ],
  },
};
List<Map<String, dynamic>> _documentRows() => [
          for (var i = 1; i <= 24; i++)
            {
              'id': i,
              'record_no': 'PV-2026-${(7600 + i * 7).toString().padLeft(4, '0')}',
              'title': i == 3 ? 'Payment voucher for a member with a very long descriptive title that keeps going' : 'Contribution statement $i',
              'status': ['draft', 'pending_approval', 'approved', 'declared_final', 'rejected'][i % 5],
              'classification': ['internal', 'confidential', 'restricted', 'public'][i % 4],
              'member_number': 'M${10000 + i}',
              'member_name': ['Sipho Dlamini', 'Thandeka Nkosi', 'Bongani Shongwe'][i % 3],
              'created_at': '2026-11-${(i % 28 + 1).toString().padLeft(2, '0')}T09:30:00Z',
              'updated_at': '2026-12-0${i % 5 + 1}T14:10:00Z',
              'document_type': ['Contribution Statement', 'Payment Voucher', 'Pension Claim'][i % 3],
              'department': 'Benefits',
              'folder_path': '/Member Records/Contribution Statements',
              'current_version_no': i % 3 + 1,
              'owner_name': 'Records Officer',
              'mime_type': 'application/pdf',
              'file_name': 'statement_$i.pdf',
              'size_bytes': 120000 + i * 3500,
              'page_count': i % 6 + 1,
              'retention_class_id': i.isEven ? 1 : null,
              'retention_class_name': i.isEven ? 'Member file' : null,
              'retention_due_at': i.isEven ? '2036-11-01T00:00:00Z' : null,
              'client_id': i % 4 == 0 ? 1 : null,
              'client_name': i % 4 == 0 ? 'Acme Holdings' : null,
              'department_id': 1,
              'owner_id': 2,
              'capabilities': i == 1 ? ['view', 'preview', 'comment'] : null,
            },
];

const _modules = [('dashboard', 'Dashboard', 'Overview'), ('repository', 'Repository', 'Records'), ('clients', 'Clients', 'Records'), ('capture', 'Capture & Scan', 'Records'), ('comments', 'Comments', 'Records'), ('workflow', 'Workflow', 'Process'), ('sharing', 'Sharing', 'Process'), ('retention', 'Retention', 'Governance'), ('audit', 'Audit', 'Governance'), ('people', 'People & Organisation', 'Administration'), ('permissions', 'Permissions', 'Administration'), ('integrations', 'Integrations', 'Administration'), ('settings', 'Settings', 'Administration')];

const _depts = ['Benefits', 'Finance', 'Legal'];

const List<(int, String, int, int?)> _people = [(1, 'Sipho Dlamini', 5, 1), (2, 'Thandeka Nkosi', 6, 1), (3, 'Bongani Shongwe', 6, 2), (4, 'Zanele Mavuso', 7, 2), (5, 'Lwazi Simelane', 6, null)];

final _comments = {
  'canComment': true,
  'pendingStep': {'stepName': 'Finance sign-off'},
  'comments': [
    {'id': 1, 'user_id': 2, 'author_name': 'Thandeka Nkosi', 'author_role': 'Records Officer', 'kind': 'comment', 'body': 'Scanned from the original; page 3 is the signed declaration.', 'created_at': '2026-12-02T09:15:00Z'},
    {'id': 2, 'user_id': 1, 'author_name': 'Sipho Dlamini', 'author_role': 'System Administrator', 'kind': 'comment', 'body': 'Thanks, member number checks out.', 'parent_id': 1, 'created_at': '2026-12-02T10:02:00Z', 'mine': true},
    {'id': 3, 'user_id': 4, 'author_name': 'Zanele Mavuso', 'author_role': 'Auditor', 'kind': 'approval', 'body': 'Amounts reconcile with the ledger.', 'step_name': 'Manager review', 'created_at': '2026-12-03T14:40:00Z'},
  ],
};
