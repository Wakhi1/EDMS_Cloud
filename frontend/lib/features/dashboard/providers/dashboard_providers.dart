import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/models/approval_item.dart';
import '../../../core/models/dashboard_insights.dart';
import '../../../core/models/dashboard_summary.dart';
import '../../../core/models/notification_item.dart';

// Each dashboard section is its own provider (not one combined call) so a
// 403 on one module (e.g. 'approvals' for a role that doesn't have it)
// doesn't blank out sections the role DOES have access to.

/// Role-shaped headline figures (documents / folders / storage by location).
final dashboardSummaryProvider = FutureProvider.autoDispose<DashboardSummary>((ref) {
  return ref.watch(reportsApiProvider).dashboardSummary();
});

/// KPIs with trend, needs-attention queue, activity, workflow, governance,
/// my work and team activity — shaped server-side by role and record access.
final dashboardInsightsProvider = FutureProvider.autoDispose<DashboardInsights>((ref) {
  return ref.watch(reportsApiProvider).dashboardInsights();
});

final dashboardApprovalsProvider = FutureProvider.autoDispose<List<ApprovalItem>>((ref) {
  return ref.watch(approvalsApiProvider).inbox(silent403: true);
});

final dashboardNotificationsProvider = FutureProvider.autoDispose<List<NotificationItem>>((ref) {
  return ref.watch(notificationsApiProvider).list();
});
