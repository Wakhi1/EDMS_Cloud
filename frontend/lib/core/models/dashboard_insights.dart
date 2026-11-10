/// GET /api/dashboard/insights — see backend/services/insights.service.js.
/// Hand-rolled (no codegen), like DashboardSummary: a read-only view model.
/// Every section is null when the caller's role can't see it ([access]).
class DashboardInsights {
  const DashboardInsights({
    required this.generatedAt,
    required this.access,
    required this.kpis,
    required this.trend,
    required this.workflow,
    required this.governance,
    required this.myWork,
    required this.team,
    required this.capture,
    required this.attention,
  });

  final DateTime generatedAt;
  final InsightAccess access;
  final InsightKpis? kpis;
  final List<TrendPoint>? trend;
  final WorkflowPerformance? workflow;
  final GovernanceHealth? governance;
  final MyWork myWork;
  final TeamActivity? team;
  final CaptureHealth? capture;
  final List<AttentionItem> attention;

  factory DashboardInsights.fromJson(Map<String, dynamic> json) {
    T? section<T>(String key, T Function(Map<String, dynamic>) parse) {
      final value = json[key];
      return value is Map<String, dynamic> ? parse(value) : null;
    }

    return DashboardInsights(
      generatedAt: DateTime.tryParse('${json['generatedAt']}')?.toLocal() ?? DateTime.now(),
      access: InsightAccess.fromJson(json['access'] as Map<String, dynamic>? ?? const {}),
      kpis: section('kpis', InsightKpis.fromJson),
      trend: json['trend'] is List ? [for (final p in json['trend'] as List) TrendPoint.fromJson(p as Map<String, dynamic>)] : null,
      workflow: section('workflow', WorkflowPerformance.fromJson),
      governance: section('governance', GovernanceHealth.fromJson),
      myWork: MyWork.fromJson(json['myWork'] as Map<String, dynamic>? ?? const {}),
      team: section('team', TeamActivity.fromJson),
      capture: section('capture', CaptureHealth.fromJson),
      attention: [for (final a in (json['attention'] as List? ?? const [])) AttentionItem.fromJson(a as Map<String, dynamic>)],
    );
  }
}

int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
double? _double(dynamic v) => v == null ? null : (v is num ? v.toDouble() : double.tryParse('$v'));

class InsightAccess {
  const InsightAccess({required this.records, required this.workflow, required this.governance, required this.capture, required this.team});

  final bool records;
  final bool workflow;
  final bool governance;
  final bool capture;
  final bool team;

  factory InsightAccess.fromJson(Map<String, dynamic> j) => InsightAccess(
    records: j['records'] == true,
    workflow: j['workflow'] == true,
    governance: j['governance'] == true,
    capture: j['capture'] == true,
    team: j['team'] == true,
  );
}

class InsightKpis {
  const InsightKpis({
    required this.totalRecords,
    required this.liveRecords,
    required this.capturedLast30,
    required this.capturedPrev30,
    required this.capturedChangePct,
    required this.pendingApproval,
    required this.declaredFinal,
    required this.pages,
    required this.bytes,
    required this.daysSinceLastCapture,
  });

  final int totalRecords;
  final int liveRecords;
  final int capturedLast30;
  final int capturedPrev30;
  final double? capturedChangePct;
  final int pendingApproval;
  final int declaredFinal;
  final int pages;
  final int bytes;
  final int? daysSinceLastCapture;

  factory InsightKpis.fromJson(Map<String, dynamic> j) => InsightKpis(
    totalRecords: _int(j['totalRecords']),
    liveRecords: _int(j['liveRecords']),
    capturedLast30: _int(j['capturedLast30']),
    capturedPrev30: _int(j['capturedPrev30']),
    capturedChangePct: _double(j['capturedChangePct']),
    pendingApproval: _int(j['pendingApproval']),
    declaredFinal: _int(j['declaredFinal']),
    pages: _int(j['pages']),
    bytes: _int(j['bytes']),
    daysSinceLastCapture: j['daysSinceLastCapture'] == null ? null : _int(j['daysSinceLastCapture']),
  );
}

class TrendPoint {
  const TrendPoint({required this.month, required this.captured, this.approved, this.rejected});

  /// "yyyy-MM".
  final String month;
  final int captured;

  /// Null when the role can't see workflow decisions.
  final int? approved;
  final int? rejected;

  factory TrendPoint.fromJson(Map<String, dynamic> j) => TrendPoint(
    month: '${j['month']}',
    captured: _int(j['captured']),
    approved: j['approved'] == null ? null : _int(j['approved']),
    rejected: j['rejected'] == null ? null : _int(j['rejected']),
  );
}

class Bottleneck {
  const Bottleneck({required this.step, required this.workflow, required this.pending, required this.avgAgeDays, required this.oldestDays, required this.overSla});

  final String step;
  final String workflow;
  final int pending;
  final double avgAgeDays;
  final int oldestDays;
  final int overSla;

  factory Bottleneck.fromJson(Map<String, dynamic> j) => Bottleneck(
    step: '${j['step']}',
    workflow: '${j['workflow']}',
    pending: _int(j['pending']),
    avgAgeDays: _double(j['avgAgeDays']) ?? 0,
    oldestDays: _int(j['oldestDays']),
    overSla: _int(j['overSla']),
  );
}

class WorkflowPerformance {
  const WorkflowPerformance({
    required this.decisions,
    required this.approved,
    required this.rejected,
    required this.approvalRatePct,
    required this.avgDecisionHours,
    required this.avgDecisionHoursPrev,
    required this.turnaroundWindow,
    required this.activeWorkflows,
    required this.completedWorkflows,
    required this.bottlenecks,
  });

  final int decisions;
  final int approved;
  final int rejected;
  final double? approvalRatePct;
  final double? avgDecisionHours;
  final double? avgDecisionHoursPrev;
  final String turnaroundWindow;
  final int activeWorkflows;
  final int completedWorkflows;
  final List<Bottleneck> bottlenecks;

  factory WorkflowPerformance.fromJson(Map<String, dynamic> j) => WorkflowPerformance(
    decisions: _int(j['decisions']),
    approved: _int(j['approved']),
    rejected: _int(j['rejected']),
    approvalRatePct: _double(j['approvalRatePct']),
    avgDecisionHours: _double(j['avgDecisionHours']),
    avgDecisionHoursPrev: _double(j['avgDecisionHoursPrev']),
    turnaroundWindow: '${j['turnaroundWindow'] ?? ''}',
    activeWorkflows: _int(j['activeWorkflows']),
    completedWorkflows: _int(j['completedWorkflows']),
    bottlenecks: [for (final b in (j['bottlenecks'] as List? ?? const [])) Bottleneck.fromJson(b as Map<String, dynamic>)],
  );
}

class CoverageItem {
  const CoverageItem({required this.key, required this.label, required this.pct, required this.count});

  final String key;
  final String label;
  final double? pct;
  final int count;

  factory CoverageItem.fromJson(Map<String, dynamic> j) =>
      CoverageItem(key: '${j['key']}', label: '${j['label']}', pct: _double(j['pct']), count: _int(j['count']));
}

class GovernanceHealth {
  const GovernanceHealth({
    required this.liveRecords,
    required this.healthScore,
    required this.coverage,
    required this.staleDrafts,
    required this.overdueDisposal,
    required this.dueForDisposal30,
  });

  final int liveRecords;
  final int? healthScore;
  final List<CoverageItem> coverage;
  final int staleDrafts;
  final int overdueDisposal;
  final int dueForDisposal30;

  factory GovernanceHealth.fromJson(Map<String, dynamic> j) => GovernanceHealth(
    liveRecords: _int(j['liveRecords']),
    healthScore: j['healthScore'] == null ? null : _int(j['healthScore']),
    coverage: [for (final c in (j['coverage'] as List? ?? const [])) CoverageItem.fromJson(c as Map<String, dynamic>)],
    staleDrafts: _int(j['staleDrafts']),
    overdueDisposal: _int(j['overdueDisposal']),
    dueForDisposal30: _int(j['dueForDisposal30']),
  );
}

class RecentRecord {
  const RecentRecord({required this.id, required this.recordNo, required this.title, required this.status, required this.updatedAt});

  final int id;
  final String recordNo;
  final String title;
  final String status;
  final DateTime? updatedAt;

  factory RecentRecord.fromJson(Map<String, dynamic> j) => RecentRecord(
    id: _int(j['id']),
    recordNo: '${j['recordNo'] ?? ''}',
    title: '${j['title'] ?? ''}',
    status: '${j['status'] ?? ''}',
    updatedAt: DateTime.tryParse('${j['updatedAt']}'),
  );
}

class MyWork {
  const MyWork({
    required this.drafts,
    required this.inApproval,
    required this.rejected,
    required this.added30,
    required this.approvalsWaiting,
    required this.oldestApprovalDays,
    required this.recent,
  });

  final int drafts;
  final int inApproval;
  final int rejected;
  final int added30;
  final int approvalsWaiting;
  final int? oldestApprovalDays;
  final List<RecentRecord> recent;

  factory MyWork.fromJson(Map<String, dynamic> j) => MyWork(
    drafts: _int(j['drafts']),
    inApproval: _int(j['inApproval']),
    rejected: _int(j['rejected']),
    added30: _int(j['added30']),
    approvalsWaiting: _int(j['approvalsWaiting']),
    oldestApprovalDays: j['oldestApprovalDays'] == null ? null : _int(j['oldestApprovalDays']),
    recent: [for (final r in (j['recent'] as List? ?? const [])) RecentRecord.fromJson(r as Map<String, dynamic>)],
  );
}

class ActiveUser {
  const ActiveUser({required this.name, required this.role, required this.actions, required this.created, required this.decisions, required this.lastActiveAt});

  final String name;
  final String? role;
  final int actions;
  final int created;
  final int decisions;
  final DateTime? lastActiveAt;

  factory ActiveUser.fromJson(Map<String, dynamic> j) => ActiveUser(
    name: '${j['name'] ?? ''}',
    role: j['role'] as String?,
    actions: _int(j['actions']),
    created: _int(j['created']),
    decisions: _int(j['decisions']),
    lastActiveAt: DateTime.tryParse('${j['lastActiveAt']}'),
  );
}

class TeamActivity {
  const TeamActivity({required this.topUsers, required this.accessDenials7, required this.lockedAccounts, required this.activeUsers30, required this.activeAccounts});

  final List<ActiveUser> topUsers;
  final int accessDenials7;
  final int lockedAccounts;
  final int activeUsers30;
  final int activeAccounts;

  factory TeamActivity.fromJson(Map<String, dynamic> j) => TeamActivity(
    topUsers: [for (final u in (j['topUsers'] as List? ?? const [])) ActiveUser.fromJson(u as Map<String, dynamic>)],
    accessDenials7: _int(j['accessDenials7']),
    lockedAccounts: _int(j['lockedAccounts']),
    activeUsers30: _int(j['activeUsers30']),
    activeAccounts: _int(j['activeAccounts']),
  );
}

class CaptureHealth {
  const CaptureHealth({required this.items30, required this.failed30, required this.duplicates30, required this.connectorsInError});

  final int items30;
  final int failed30;
  final int duplicates30;
  final List<String> connectorsInError;

  factory CaptureHealth.fromJson(Map<String, dynamic> j) => CaptureHealth(
    items30: _int(j['items30']),
    failed30: _int(j['failed30']),
    duplicates30: _int(j['duplicates30']),
    connectorsInError: [for (final c in (j['connectorsInError'] as List? ?? const [])) '$c'],
  );
}

/// One ranked "needs attention" entry. [severity]: critical | warning | info.
class AttentionItem {
  const AttentionItem({required this.severity, required this.title, required this.detail, required this.route});

  final String severity;
  final String title;
  final String detail;
  final String route;

  factory AttentionItem.fromJson(Map<String, dynamic> j) =>
      AttentionItem(severity: '${j['severity']}', title: '${j['title']}', detail: '${j['detail'] ?? ''}', route: '${j['route'] ?? '/'}');
}
