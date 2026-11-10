/// GET /api/reports/summary — headline KPIs for the current Reports filters,
/// the same KPIs for the equal-length period before (only when a full date
/// range is set), generated key findings, and the section keys this role
/// may see. Hand-rolled view model, like DashboardInsights.
class ReportsSummary {
  const ReportsSummary({required this.current, required this.previous, required this.previousFrom, required this.previousTo, required this.findings, required this.allowedSections});

  final PeriodKpis current;
  final PeriodKpis? previous;
  final String? previousFrom;
  final String? previousTo;
  final List<Finding> findings;
  final Set<String> allowedSections;

  factory ReportsSummary.fromJson(Map<String, dynamic> j) {
    final period = j['previousPeriod'] as Map<String, dynamic>?;
    return ReportsSummary(
      current: PeriodKpis.fromJson(j['current'] as Map<String, dynamic>),
      previous: j['previous'] is Map<String, dynamic> ? PeriodKpis.fromJson(j['previous'] as Map<String, dynamic>) : null,
      previousFrom: period?['from'] as String?,
      previousTo: period?['to'] as String?,
      findings: [for (final f in (j['findings'] as List? ?? const [])) Finding.fromJson(f as Map<String, dynamic>)],
      allowedSections: {for (final s in (j['allowedSections'] as List? ?? const [])) '$s'},
    );
  }
}

class PeriodKpis {
  const PeriodKpis({
    required this.records,
    required this.live,
    required this.pendingApproval,
    required this.approved,
    required this.rejected,
    required this.disposed,
    required this.noRetention,
    required this.confidential,
    required this.pages,
    required this.bytes,
    required this.avgDecisionHours,
  });

  final int records;
  final int live;
  final int pendingApproval;
  final int approved;
  final int rejected;
  final int disposed;
  final int noRetention;
  final int confidential;
  final int pages;
  final int bytes;
  final double? avgDecisionHours;

  static int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

  factory PeriodKpis.fromJson(Map<String, dynamic> j) => PeriodKpis(
    records: _i(j['records']),
    live: _i(j['live']),
    pendingApproval: _i(j['pendingApproval']),
    approved: _i(j['approved']),
    rejected: _i(j['rejected']),
    disposed: _i(j['disposed']),
    noRetention: _i(j['noRetention']),
    confidential: _i(j['confidential']),
    pages: _i(j['pages']),
    bytes: _i(j['bytes']),
    avgDecisionHours: j['avgDecisionHours'] == null ? null : (j['avgDecisionHours'] as num).toDouble(),
  );
}

/// [severity]: critical | warning | positive | info.
class Finding {
  const Finding({required this.severity, required this.text});

  final String severity;
  final String text;

  factory Finding.fromJson(Map<String, dynamic> j) => Finding(severity: '${j['severity']}', text: '${j['text']}');
}
