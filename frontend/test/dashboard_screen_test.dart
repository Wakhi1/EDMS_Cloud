import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pspf_edms_app/core/auth/auth_providers.dart';
import 'package:pspf_edms_app/core/models/dashboard_insights.dart';
import 'package:pspf_edms_app/core/models/dashboard_summary.dart';
import 'package:pspf_edms_app/core/theme/pspf_tokens.dart';
import 'package:pspf_edms_app/features/dashboard/presentation/dashboard_screen.dart';
import 'package:pspf_edms_app/features/dashboard/providers/dashboard_providers.dart';

/// Shaped like a real System Administrator response from GET /api/dashboard/insights.
final _insights = DashboardInsights.fromJson({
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
});

final _summary = DashboardSummary.fromJson({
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
});

Future<void> _pumpAt(WidgetTester tester, Size size, {DashboardInsights? insights}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => null),
        dashboardInsightsProvider.overrideWith((ref) async => insights ?? _insights),
        dashboardSummaryProvider.overrideWith((ref) async => _summary),
        dashboardApprovalsProvider.overrideWith((ref) async => const []),
      ],
      child: MaterialApp(
        theme: ThemeData(extensions: [PspfTokens.light]),
        home: const Scaffold(body: DashboardScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final (name, size) in [('desktop', const Size(1600, 2400)), ('tablet', const Size(900, 3600)), ('phone', const Size(390, 6000))]) {
    testWidgets('dashboard lays out without overflow on $name', (tester) async {
      await _pumpAt(tester, size);
      expect(tester.takeException(), isNull);
      expect(find.text('Needs attention'), findsOneWidget);
      expect(find.text('Workflow performance'), findsOneWidget);
      expect(find.text('Records governance'), findsOneWidget);
      expect(find.text('3 approvals past SLA'), findsOneWidget);
    });
  }

  testWidgets('sections a role cannot see are left out, not shown empty', (tester) async {
    final limited = DashboardInsights.fromJson({
      'generatedAt': DateTime.now().toIso8601String(),
      'access': {'records': true, 'workflow': false, 'governance': false, 'capture': false, 'team': false},
      'kpis': {'totalRecords': 1, 'liveRecords': 1, 'capturedLast30': 0, 'capturedPrev30': 0, 'pendingApproval': 0, 'declaredFinal': 0, 'pages': 1, 'bytes': 10, 'daysSinceLastCapture': 80},
      'trend': [{'month': '2026-11', 'captured': 1, 'approved': null, 'rejected': null}],
      'myWork': {'drafts': 0, 'inApproval': 0, 'rejected': 0, 'added30': 0, 'approvalsWaiting': 0, 'recent': []},
      'attention': [],
    });
    await _pumpAt(tester, const Size(1600, 2400), insights: limited);
    expect(tester.takeException(), isNull);
    expect(find.text('Workflow performance'), findsNothing);
    expect(find.text('Records governance'), findsNothing);
    expect(find.textContaining('Team activity'), findsNothing);
    expect(find.text('All clear — nothing needs your attention.'), findsOneWidget);
  });
}
