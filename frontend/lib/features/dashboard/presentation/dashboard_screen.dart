import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/models/count_item.dart';
import '../../../core/models/dashboard_insights.dart';
import '../../../core/models/dashboard_summary.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/pspf_tokens.dart';
import '../../../core/theme/ui_config.dart';
import '../../../core/utils/format_bytes.dart';
import '../../../core/widgets/status_chip.dart';
import '../providers/dashboard_providers.dart';

/// Role-shaped overview. Two calls feed it: GET /api/dashboard/insights
/// (KPIs with trend, needs-attention queue, activity, workflow performance,
/// governance health, my work, team activity) and GET /api/dashboard/summary
/// (status mix, top types, storage). The server leaves out what the role
/// can't see, so sections simply don't appear — no "not available" noise.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final user = ref.watch(currentUserProvider);
    final insightsAsync = ref.watch(dashboardInsightsProvider);
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final insights = insightsAsync.valueOrNull;
    final summary = summaryAsync.valueOrNull;
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    // Spacing and which widgets show are user-configurable (Settings → Appearance).
    final ui = context.ui;
    final gap = ui.gap;
    T? shown<T>(String key, T? widget) => ui.dashboardShows(key) ? widget : null;

    void refresh() {
      ref.invalidate(dashboardInsightsProvider);
      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(dashboardApprovalsProvider);
    }

    /// Lays cells side by side on wide screens (by flex), stacked otherwise; null cells are skipped.
    Widget row(List<(int, Widget?)> cells) {
      final visible = cells.where((c) => c.$2 != null).toList();
      if (visible.isEmpty) return const SizedBox.shrink();
      final children = wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < visible.length; i++) ...[if (i > 0) SizedBox(width: gap), Expanded(flex: visible[i].$1, child: visible[i].$2!)],
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < visible.length; i++) ...[if (i > 0) SizedBox(height: gap), visible[i].$2!],
              ],
            );
      return Padding(padding: EdgeInsets.only(bottom: gap), child: children);
    }

    final docs = summary?.documents;

    return RefreshIndicator(
      onRefresh: () async => refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: context.ui.pagePadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(name: user?.fullName ?? '', role: user?.role ?? '', updatedAt: insights?.generatedAt, onRefresh: refresh, busy: insightsAsync.isLoading),
            const SizedBox(height: 16),
            if (insightsAsync.hasError && insights == null)
              _Panel(
                title: 'Insights unavailable',
                child: Text('${insightsAsync.error}', style: TextStyle(color: tokens.ink2, fontSize: 12.5)),
              )
            else if (insights == null)
              const _LoadingSkeleton()
            else ...[
              if (ui.dashboardShows('kpis')) ...[
                _KpiStrip(insights: insights, summary: summary),
                SizedBox(height: gap),
              ],
              row([
                (5, shown('attention', _AttentionPanel(items: insights.attention))),
                (7, shown('activity', insights.trend != null ? _ActivityPanel(points: insights.trend!) : null)),
              ]),
              row([
                (4, shown('workflow', insights.workflow != null ? _WorkflowPanel(workflow: insights.workflow!) : null)),
                (4, shown('governance', insights.governance != null ? _GovernancePanel(gov: insights.governance!) : null)),
                (4, shown('myWork', _MyWorkPanel(work: insights.myWork, canSeeRecords: insights.access.records))),
              ]),
              row([
                (4, shown('status', docs != null ? _StatusPanel(docs: docs) : null)),
                (4, shown('types', docs != null && docs.byType.isNotEmpty ? _TypesPanel(types: docs.byType, total: docs.live) : null)),
                (4, shown('storage', summary?.storage != null ? _StoragePanel(storage: summary!.storage!) : null)),
                (4, shown('team', insights.team != null ? _TeamPanel(team: insights.team!) : null)),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Formatting
// ---------------------------------------------------------------------------

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String _compact(int n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(n >= 10000000 ? 0 : 1)}M';
  if (n >= 10000) return '${(n / 1000).toStringAsFixed(n >= 100000 ? 0 : 1)}k';
  return n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
}

/// "under 1 h" / "5.5 h" / "2.3 days".
String _duration(double hours) {
  if (hours < 1) return '< 1 h';
  if (hours < 24) return '${hours.toStringAsFixed(hours < 10 ? 1 : 0)} h';
  final days = hours / 24;
  return '${days.toStringAsFixed(days < 10 ? 1 : 0)} days';
}

/// "2026-08" -> "Aug" (or "Aug 25" for January, so the year turn is visible).
String _monthLabel(String key, {bool withYear = false}) {
  final parts = key.split('-');
  if (parts.length != 2) return key;
  final m = int.tryParse(parts[1]) ?? 1;
  final label = _months[(m - 1).clamp(0, 11)];
  return withYear || m == 1 ? '$label ${parts[0].substring(2)}' : label;
}

String _ago(DateTime? t) {
  if (t == null) return '';
  final d = DateTime.now().difference(t.toLocal());
  if (d.inMinutes < 1) return 'just now';
  if (d.inHours < 1) return '${d.inMinutes} min ago';
  if (d.inDays < 1) return '${d.inHours} h ago';
  if (d.inDays < 30) return '${d.inDays} d ago';
  return '${_months[t.month - 1]} ${t.day}';
}

Color _severityColor(PspfTokens t, String severity) => switch (severity) {
  'critical' => t.bad,
  'warning' => t.warn,
  'positive' => t.ok,
  _ => t.info,
};

IconData _severityIcon(String severity) => switch (severity) {
  'critical' => PhosphorIconsFill.warningOctagon,
  'warning' => PhosphorIconsFill.warning,
  'positive' => PhosphorIconsFill.checkCircle,
  _ => PhosphorIconsFill.info,
};

// ---------------------------------------------------------------------------
// Header & building blocks
// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header({required this.name, required this.role, required this.updatedAt, required this.onRefresh, required this.busy});

  final String name;
  final String role;
  final DateTime? updatedAt;
  final VoidCallback onRefresh;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final now = DateTime.now();
    final greeting = now.hour < 12 ? 'Good morning' : (now.hour < 17 ? 'Good afternoon' : 'Good evening');
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final first = name.split(' ').first;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(first.isEmpty ? 'Dashboard' : '$greeting, $first', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (role.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      color: tokens.accT,
                      child: Text(
                        role.toUpperCase(),
                        style: TextStyle(fontSize: 9.5, letterSpacing: 0.6, fontWeight: FontWeight.w700, color: tokens.accD),
                      ),
                    ),
                  Text('${days[now.weekday - 1]}, ${now.day} ${_months[now.month - 1]} ${now.year}', style: TextStyle(fontSize: 12.5, color: tokens.ink2)),
                  if (updatedAt != null) Text('·  Updated ${_ago(updatedAt)}', style: TextStyle(fontSize: 12, color: tokens.ink3)),
                ],
              ),
            ],
          ),
        ),
        OutlinedButton.icon(
          onPressed: busy ? null : onRefresh,
          icon: busy
              ? const SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(PhosphorIconsRegular.arrowClockwise, size: 14),
          label: const Text('Refresh', style: TextStyle(fontSize: 12)),
        ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child, this.subtitle, this.actionLabel, this.onAction, this.icon});

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget child;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(clipBehavior: context.ui.cardClip, 
      decoration: BoxDecoration(borderRadius: context.ui.cardRadius, 
        color: tokens.surf,
        border: context.ui.cardBorder(tokens.line),
      ),
      padding: EdgeInsets.all(context.ui.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[Icon(icon, size: 15, color: tokens.accD), const SizedBox(width: 7)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontSize: context.ui.isCarbon ? 14 : 13, fontWeight: context.ui.isCarbon ? FontWeight.w600 : FontWeight.w700)),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: tokens.ink3),
                      ),
                  ],
                ),
              ),
              if (actionLabel != null)
                InkWell(
                  onTap: onAction,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          actionLabel!,
                          style: TextStyle(fontSize: 11.5, color: tokens.accD, fontWeight: FontWeight.w600),
                        ),
                        Icon(PhosphorIconsRegular.caretRight, size: 12, color: tokens.accD),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _Meter extends StatelessWidget {
  const _Meter({required this.fraction, required this.color, this.height = 6});

  final double fraction;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          Container(color: context.tokens.surf2),
          FractionallySizedBox(
            widthFactor: fraction.isNaN ? 0 : fraction.clamp(0, 1).toDouble(),
            child: Container(color: color),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.message, {this.icon});

  final String message;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon ?? PhosphorIconsRegular.tray, size: 16, color: tokens.ink3),
          const SizedBox(width: 8),
          Flexible(
            child: Text(message, style: TextStyle(fontSize: 12, color: tokens.ink2)),
          ),
        ],
      ),
    );
  }
}

/// Grey placeholders in the dashboard's shape while the first load runs.
class _LoadingSkeleton extends StatelessWidget {
  const _LoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    Widget block(double height) => Container(clipBehavior: context.ui.cardClip, 
      height: height,
      decoration: BoxDecoration(borderRadius: context.ui.cardRadius, 
        color: tokens.surf,
        border: context.ui.cardBorder(tokens.line),
      ),
    );
    return Column(
      children: [
        block(92),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(flex: 5, child: block(260)),
            const SizedBox(width: 14),
            Expanded(flex: 7, child: block(260)),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// KPI strip
// ---------------------------------------------------------------------------

class _Kpi {
  const _Kpi({required this.icon, required this.label, required this.value, this.sub, this.deltaPct, this.lowerIsBetter = false, this.spark, this.route, this.gauge});

  final IconData icon;
  final String label;
  final String value;
  final String? sub;
  final double? deltaPct;
  final bool lowerIsBetter;
  final List<double>? spark;
  final String? route;

  /// 0..1 — draws a small progress ring instead of a sparkline.
  final double? gauge;
}

class _KpiStrip extends StatelessWidget {
  const _KpiStrip({required this.insights, required this.summary});

  final DashboardInsights insights;
  final DashboardSummary? summary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final k = insights.kpis;
    final w = insights.workflow;
    final g = insights.governance;
    final storage = summary?.storage;
    final spark = insights.trend?.map((p) => p.captured.toDouble()).toList();

    final kpis = <_Kpi>[
      if (k != null)
        _Kpi(
          icon: PhosphorIconsRegular.files,
          label: 'Live records',
          value: _compact(k.liveRecords),
          sub: '${_compact(k.pages)} pages · ${formatBytes(k.bytes)}',
          spark: spark,
          route: RoutePaths.repository,
        ),
      if (k != null)
        _Kpi(
          icon: PhosphorIconsRegular.trayArrowDown,
          label: 'Captured · 30 days',
          value: _compact(k.capturedLast30),
          deltaPct: k.capturedChangePct,
          sub: k.capturedLast30 == 0 && k.daysSinceLastCapture != null
              ? 'Last capture ${k.daysSinceLastCapture} days ago'
              : 'vs ${k.capturedPrev30} the 30 days before',
        ),
      if (k != null)
        _Kpi(
          icon: PhosphorIconsRegular.hourglassMedium,
          label: 'In approval',
          value: _compact(k.pendingApproval),
          sub: w != null ? '${w.activeWorkflows} active workflow${w.activeWorkflows == 1 ? '' : 's'}' : 'records awaiting a decision',
        ),
      if (w != null)
        _Kpi(
          icon: PhosphorIconsRegular.timer,
          label: 'Decision time',
          value: w.avgDecisionHours == null ? '—' : _duration(w.avgDecisionHours!),
          deltaPct: w.avgDecisionHours != null && w.avgDecisionHoursPrev != null && w.avgDecisionHoursPrev! > 0
              ? ((w.avgDecisionHours! - w.avgDecisionHoursPrev!) / w.avgDecisionHoursPrev!) * 100
              : null,
          lowerIsBetter: true,
          sub: w.approvalRatePct == null ? 'no decisions yet' : '${w.approvalRatePct!.toStringAsFixed(0)}% approved · ${w.turnaroundWindow}',
          route: '/approvals',
        ),
      if (g != null && g.healthScore != null)
        _Kpi(
          icon: PhosphorIconsRegular.shieldCheck,
          label: 'Records health',
          value: '${g.healthScore}%',
          gauge: g.healthScore! / 100,
          sub: 'metadata & retention coverage',
          route: '/retention',
        ),
      if (storage != null)
        _Kpi(
          icon: PhosphorIconsRegular.hardDrives,
          label: 'Storage',
          value: formatBytes(storage.usedBytes),
          gauge: storage.capacityBytes > 0 ? storage.usedBytes / storage.capacityBytes : null,
          sub: storage.capacityBytes > 0
              ? '${(storage.usedBytes / storage.capacityBytes * 100).toStringAsFixed(1)}% of ${formatBytes(storage.capacityBytes)}'
              : '${storage.objectCount} objects',
        ),
    ];
    if (kpis.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final perRow = constraints.maxWidth >= 1100 ? kpis.length : (constraints.maxWidth >= 640 ? 3 : 2);
        const gap = 10.0;
        final cellWidth = (constraints.maxWidth - gap * (perRow - 1)) / perRow;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final kpi in kpis)
              SizedBox(
                width: cellWidth,
                child: _KpiTile(kpi: kpi, tokens: tokens),
              ),
          ],
        );
      },
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.kpi, required this.tokens});

  final _Kpi kpi;
  final PspfTokens tokens;

  @override
  Widget build(BuildContext context) {
    final delta = kpi.deltaPct;
    final good = delta == null ? null : (kpi.lowerIsBetter ? delta < 0 : delta > 0);
    final ui = context.ui;
    final edge = ui.b('showCardBorders') && ui.borderWidth > 0 ? BorderSide(color: tokens.line, width: ui.borderWidth) : BorderSide.none;
    return Material(
      color: tokens.surf,
      borderRadius: ui.cardRadius,
      clipBehavior: ui.cardClip,
      elevation: ui.d('cardElevation'),
      child: InkWell(
        onTap: kpi.route == null ? null : () => context.go(kpi.route!),
        child: Container(
          height: 76 + ui.d('kpiValueSize'),
          padding: EdgeInsets.fromLTRB(ui.cardPadding, ui.cardPadding * 0.8, ui.cardPadding * 0.8, ui.cardPadding * 0.65),
          decoration: BoxDecoration(
            borderRadius: ui.d('radiusCard') > 0 && edge == BorderSide.none ? ui.cardRadius : null,
            border: ui.d('radiusCard') > 0
                ? (edge == BorderSide.none ? null : Border.fromBorderSide(edge))
                : Border(
                    top: ui.b('kpiAccentBar') ? BorderSide(color: tokens.acc, width: 2) : edge,
                    left: edge,
                    right: edge,
                    bottom: edge,
                  ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(kpi.icon, size: 13, color: tokens.ink3),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            ui.isCarbon ? kpi.label : kpi.label.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ui.isCarbon
                                ? TextStyle(fontSize: 12, letterSpacing: 0.32, color: tokens.ink2)
                                : TextStyle(fontSize: 10, letterSpacing: 0.6, fontWeight: FontWeight.w700, color: tokens.ink2),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Flexible(
                          child: Text(
                            kpi.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: ui.d('kpiValueSize') * (ui.isCarbon ? 1 : 0.82),
                              fontWeight: ui.isCarbon ? FontWeight.w300 : FontWeight.w700,
                              color: tokens.ink,
                              height: 1.05,
                            ),
                          ),
                        ),
                        if (delta != null && delta.abs() >= 0.1) ...[
                          const SizedBox(width: 6),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: _DeltaChip(pct: delta, good: good!),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      kpi.sub ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, color: tokens.ink3),
                    ),
                  ],
                ),
              ),
              if (kpi.gauge != null)
                Padding(
                  padding: const EdgeInsets.only(left: 6, top: 14),
                  child: _Ring(fraction: kpi.gauge!, tokens: tokens),
                )
              else if (kpi.spark != null && kpi.spark!.any((v) => v > 0))
                Padding(
                  padding: const EdgeInsets.only(left: 6, top: 18),
                  child: SizedBox(width: 64, height: 34, child: _Sparkline(values: kpi.spark!, color: tokens.acc)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeltaChip extends StatelessWidget {
  const _DeltaChip({required this.pct, required this.good});

  final double pct;
  final bool good;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final color = good ? tokens.ok : tokens.bad;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      color: color.withValues(alpha: 0.12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(pct > 0 ? PhosphorIconsBold.arrowUpRight : PhosphorIconsBold.arrowDownRight, size: 10, color: color),
          const SizedBox(width: 2),
          Text(
            '${pct.abs().toStringAsFixed(pct.abs() < 10 ? 1 : 0)}%',
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

class _Sparkline extends StatelessWidget {
  const _Sparkline({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final maxY = values.fold<double>(0, math.max);
    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxY == 0 ? 1 : maxY * 1.15,
        titlesData: const FlTitlesData(show: false),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        lineTouchData: const LineTouchData(enabled: false),
        lineBarsData: [
          LineChartBarData(
            spots: [for (var i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i])],
            isCurved: true,
            preventCurveOverShooting: true,
            color: color,
            barWidth: 1.6,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.14)),
          ),
        ],
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.fraction, required this.tokens});

  final double fraction;
  final PspfTokens tokens;

  @override
  Widget build(BuildContext context) {
    final f = fraction.clamp(0, 1).toDouble();
    return SizedBox(
      width: 40,
      height: 40,
      child: CircularProgressIndicator(
        value: f,
        strokeWidth: 5,
        backgroundColor: tokens.surf2,
        color: f >= 0.9 ? tokens.bad : (f >= 0.75 ? tokens.warn : tokens.acc),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Needs attention
// ---------------------------------------------------------------------------

class _AttentionPanel extends StatelessWidget {
  const _AttentionPanel({required this.items});

  final List<AttentionItem> items;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final critical = items.where((i) => i.severity == 'critical').length;
    return _Panel(
      title: 'Needs attention',
      icon: PhosphorIconsRegular.bellRinging,
      subtitle: items.isEmpty ? 'Nothing needs action right now' : '${items.length} item${items.length == 1 ? '' : 's'}${critical > 0 ? ' · $critical critical' : ''}',
      child: items.isEmpty
          ? const _Empty('All clear — nothing needs your attention.', icon: PhosphorIconsRegular.checkCircle)
          : Column(
              children: [
                for (final item in items.take(7))
                  InkWell(
                    onTap: () => context.go(item.route),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                      decoration: BoxDecoration(
                        color: _severityColor(tokens, item.severity).withValues(alpha: 0.06),
                        border: Border(left: BorderSide(color: _severityColor(tokens, item.severity), width: 3)),
                      ),
                      child: Row(
                        children: [
                          Icon(_severityIcon(item.severity), size: 15, color: _severityColor(tokens, item.severity)),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.title, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                                if (item.detail.isNotEmpty)
                                  Text(
                                    item.detail,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 11, color: tokens.ink2),
                                  ),
                              ],
                            ),
                          ),
                          Icon(PhosphorIconsRegular.caretRight, size: 13, color: tokens.ink3),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// 12-month activity
// ---------------------------------------------------------------------------

class _ActivityPanel extends StatelessWidget {
  const _ActivityPanel({required this.points});

  final List<TrendPoint> points;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final showDecisions = points.any((p) => p.approved != null);
    final captured = points.fold<int>(0, (s, p) => s + p.captured);
    final decisions = points.fold<int>(0, (s, p) => s + (p.approved ?? 0) + (p.rejected ?? 0));
    final busiest = points.isEmpty ? null : points.reduce((a, b) => b.captured > a.captured ? b : a);
    final maxY = points.fold<int>(0, (m, p) => math.max(m, math.max(p.captured, (p.approved ?? 0) + (p.rejected ?? 0)))).toDouble();
    final step = maxY <= 0 ? 1.0 : (maxY * 1.1 / 4).ceilToDouble();

    Widget legend(Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 9, height: 9, color: color),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(fontSize: 11, color: tokens.ink2)),
      ],
    );

    return _Panel(
      title: 'Activity · last 12 months',
      icon: PhosphorIconsRegular.chartBar,
      subtitle: [
        '$captured records captured',
        if (showDecisions) '$decisions approval decisions',
        if (busiest != null && busiest.captured > 0) 'busiest: ${_monthLabel(busiest.month, withYear: true)}',
      ].join(' · '),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 14,
            children: [
              legend(tokens.acc, 'Captured'),
              if (showDecisions) legend(tokens.ok, 'Approved'),
              if (showDecisions) legend(tokens.bad, 'Rejected'),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 210,
            child: captured == 0 && decisions == 0
                ? const _Empty('No activity in the last 12 months.')
                : BarChart(
                    BarChartData(
                      maxY: step * 4,
                      alignment: BarChartAlignment.spaceAround,
                      borderData: FlBorderData(show: false),
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        horizontalInterval: step,
                        getDrawingHorizontalLine: (_) => FlLine(color: tokens.line, strokeWidth: 1, dashArray: const [3, 4]),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            interval: step,
                            getTitlesWidget: (v, _) => Text(v.round().toString(), style: TextStyle(fontSize: 10, color: tokens.ink3)),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 22,
                            getTitlesWidget: (v, _) {
                              final i = v.toInt();
                              if (i < 0 || i >= points.length) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(_monthLabel(points[i].month), style: TextStyle(fontSize: 10, color: tokens.ink3)),
                              );
                            },
                          ),
                        ),
                      ),
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipColor: (_) => tokens.ink,
                          tooltipBorderRadius: BorderRadius.zero,
                          getTooltipItem: (group, _, rod, rodIndex) {
                            final p = points[group.x];
                            final text = rodIndex == 0 ? '${p.captured} captured' : '${p.approved ?? 0} approved · ${p.rejected ?? 0} rejected';
                            return BarTooltipItem(
                              '${_monthLabel(p.month, withYear: true)}\n',
                              TextStyle(fontSize: 10.5, color: tokens.surf2),
                              children: [
                                TextSpan(
                                  text: text,
                                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: tokens.surf),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      barGroups: [
                        for (var i = 0; i < points.length; i++)
                          BarChartGroupData(
                            x: i,
                            barsSpace: 3,
                            barRods: [
                              BarChartRodData(toY: points[i].captured.toDouble(), color: tokens.acc, width: showDecisions ? 9 : 16, borderRadius: BorderRadius.zero),
                              if (showDecisions)
                                BarChartRodData(
                                  toY: ((points[i].approved ?? 0) + (points[i].rejected ?? 0)).toDouble(),
                                  width: 9,
                                  borderRadius: BorderRadius.zero,
                                  color: tokens.ok,
                                  rodStackItems: [
                                    BarChartRodStackItem(0, (points[i].approved ?? 0).toDouble(), tokens.ok),
                                    BarChartRodStackItem(
                                      (points[i].approved ?? 0).toDouble(),
                                      ((points[i].approved ?? 0) + (points[i].rejected ?? 0)).toDouble(),
                                      tokens.bad,
                                    ),
                                  ],
                                ),
                            ],
                          ),
                      ],
                    ),
                    duration: const Duration(milliseconds: 300),
                  ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Workflow performance
// ---------------------------------------------------------------------------

class _WorkflowPanel extends StatelessWidget {
  const _WorkflowPanel({required this.workflow});

  final WorkflowPerformance workflow;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final w = workflow;

    Widget figure(String label, String value, {Color? color}) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: color ?? tokens.ink),
          ),
          Text(label, style: TextStyle(fontSize: 10.5, color: tokens.ink3)),
        ],
      ),
    );

    return _Panel(
      title: 'Workflow performance',
      icon: PhosphorIconsRegular.flowArrow,
      subtitle: '${w.decisions} decisions · ${w.completedWorkflows} workflows completed',
      actionLabel: 'Approvals',
      onAction: () => context.go('/approvals'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              figure('approval rate', w.approvalRatePct == null ? '—' : '${w.approvalRatePct!.toStringAsFixed(0)}%', color: tokens.ok),
              figure('avg decision', w.avgDecisionHours == null ? '—' : _duration(w.avgDecisionHours!)),
              figure('in progress', '${w.activeWorkflows}', color: w.activeWorkflows > 0 ? tokens.warn : null),
            ],
          ),
          if (w.decisions > 0) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: math.max(w.approved, 1),
                  child: Container(height: 6, color: tokens.ok),
                ),
                if (w.rejected > 0)
                  Expanded(
                    flex: w.rejected,
                    child: Container(height: 6, color: tokens.bad),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text('${w.approved} approved · ${w.rejected} rejected', style: TextStyle(fontSize: 10.5, color: tokens.ink3)),
          ],
          const SizedBox(height: 14),
          Text(
            'WHERE WORK IS WAITING',
            style: TextStyle(fontSize: 10, letterSpacing: 0.6, fontWeight: FontWeight.w700, color: tokens.ink2),
          ),
          const SizedBox(height: 6),
          if (w.bottlenecks.isEmpty)
            const _Empty('No approvals are pending.', icon: PhosphorIconsRegular.checkCircle)
          else
            for (final b in w.bottlenecks)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: tokens.line)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b.step, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          Text(
                            '${b.workflow} · avg ${b.avgAgeDays.toStringAsFixed(1)} d, oldest ${b.oldestDays} d',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 10.5, color: tokens.ink3),
                          ),
                        ],
                      ),
                    ),
                    if (b.overSla > 0)
                      Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        color: tokens.bad.withValues(alpha: 0.12),
                        child: Text(
                          '${b.overSla} OVER SLA',
                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: tokens.bad),
                        ),
                      ),
                    Text('${b.pending}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Governance health
// ---------------------------------------------------------------------------

class _GovernancePanel extends StatelessWidget {
  const _GovernancePanel({required this.gov});

  final GovernanceHealth gov;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    Color scoreColor(double pct) => pct >= 80 ? tokens.ok : (pct >= 50 ? tokens.warn : tokens.bad);

    Widget stat(String label, int value, Color color, [String? route]) => Expanded(
      child: InkWell(
        onTap: route == null || value == 0 ? null : () => context.go(route),
        child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        color: (value > 0 ? color : tokens.ink3).withValues(alpha: 0.07),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$value',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: value > 0 ? color : tokens.ink2),
            ),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, color: tokens.ink2)),
          ],
        ),
      ),
      ),
    );

    // Coverage rows that lead to a worklist of the records missing it.
    String? coverageRoute(CoverageItem c) => switch (c.key) {
      'retention' => '${RoutePaths.repository}?retention=none',
      _ => null,
    };

    return _Panel(
      title: 'Records governance',
      icon: PhosphorIconsRegular.shieldCheck,
      subtitle: 'Across ${gov.liveRecords} live records you can access',
      actionLabel: 'Retention',
      onAction: () => context.go('/retention'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (gov.healthScore != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${gov.healthScore}',
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, height: 1, color: scoreColor(gov.healthScore!.toDouble())),
                ),
                Text(
                  ' / 100',
                  style: TextStyle(fontSize: 13, color: tokens.ink3),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    gov.healthScore! >= 80
                        ? 'Well governed'
                        : gov.healthScore! >= 50
                        ? 'Gaps to close'
                        : 'Weak coverage',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: scoreColor(gov.healthScore!.toDouble())),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          for (final c in gov.coverage)
            Builder(
              builder: (context) {
                final route = coverageRoute(c);
                final missing = gov.liveRecords - c.count;
                final clickable = route != null && missing > 0;
                final row = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(c.label, style: const TextStyle(fontSize: 11.5), overflow: TextOverflow.ellipsis),
                        ),
                        if (clickable) ...[
                          Text(
                            '$missing without',
                            style: TextStyle(fontSize: 11, color: tokens.acc, decoration: TextDecoration.underline, decorationColor: tokens.acc),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          c.pct == null ? '—' : '${c.pct!.toStringAsFixed(c.pct! % 1 == 0 ? 0 : 1)}%',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c.pct == null ? tokens.ink3 : scoreColor(c.pct!)),
                        ),
                        if (clickable) Icon(Icons.chevron_right, size: 16, color: tokens.ink3),
                      ],
                    ),
                    const SizedBox(height: 4),
                    _Meter(fraction: (c.pct ?? 0) / 100, color: c.pct == null ? tokens.line2 : scoreColor(c.pct!), height: 5),
                    const SizedBox(height: 9),
                  ],
                );
                if (!clickable) return row;
                return Tooltip(
                  message: 'Open the $missing record${missing == 1 ? '' : 's'} without a retention class',
                  child: InkWell(onTap: () => context.go(route), child: row),
                );
              },
            ),
          const SizedBox(height: 2),
          Row(
            children: [
              stat('overdue disposal', gov.overdueDisposal, tokens.bad),
              const SizedBox(width: 6),
              stat('due in 30 days', gov.dueForDisposal30, tokens.warn),
              const SizedBox(width: 6),
              stat('stale drafts', gov.staleDrafts, tokens.info, '${RoutePaths.repository}?status=draft'),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// My work
// ---------------------------------------------------------------------------

class _MyWorkPanel extends ConsumerWidget {
  const _MyWorkPanel({required this.work, required this.canSeeRecords});

  final MyWork work;
  final bool canSeeRecords;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final approvals = ref.watch(dashboardApprovalsProvider);
    final inbox = approvals.valueOrNull ?? const [];

    Widget counter(String label, int value, IconData icon, Color color, String route) => Expanded(
      child: InkWell(
        onTap: () => context.go(route),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 7, 8, 7),
          decoration: BoxDecoration(borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 12, color: value > 0 ? color : tokens.ink3),
                  const SizedBox(width: 4),
                  Text(
                    '$value',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: value > 0 ? tokens.ink : tokens.ink3),
                  ),
                ],
              ),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, color: tokens.ink2)),
            ],
          ),
        ),
      ),
    );

    return _Panel(
      title: 'My work',
      icon: PhosphorIconsRegular.userFocus,
      subtitle: work.added30 > 0 ? '${work.added30} records added by you in 30 days' : 'Your records and decisions',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              counter('to approve', work.approvalsWaiting, PhosphorIconsFill.sealCheck, tokens.warn, '/approvals'),
              const SizedBox(width: 6),
              counter('my drafts', work.drafts, PhosphorIconsFill.pencilSimple, tokens.info, RoutePaths.repository),
              const SizedBox(width: 6),
              counter('in approval', work.inApproval, PhosphorIconsFill.hourglassMedium, tokens.acc, RoutePaths.repository),
              const SizedBox(width: 6),
              counter('rejected', work.rejected, PhosphorIconsFill.xCircle, tokens.bad, RoutePaths.repository),
            ],
          ),
          if (inbox.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'WAITING ON YOU',
              style: TextStyle(fontSize: 10, letterSpacing: 0.6, fontWeight: FontWeight.w700, color: tokens.ink2),
            ),
            for (final a in inbox.take(3))
              InkWell(
                onTap: () => context.go('/approvals'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: tokens.line)),
                  ),
                  child: Row(
                    children: [
                      Icon(PhosphorIconsRegular.sealCheck, size: 14, color: tokens.warn),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          a.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(a.stepName, style: TextStyle(fontSize: 10.5, color: tokens.ink3)),
                    ],
                  ),
                ),
              ),
          ],
          if (work.recent.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'RECENTLY UPDATED',
              style: TextStyle(fontSize: 10, letterSpacing: 0.6, fontWeight: FontWeight.w700, color: tokens.ink2),
            ),
            for (final r in work.recent)
              InkWell(
                onTap: () => context.go(RoutePaths.viewerFor('${r.id}')),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: tokens.line)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            Text('${r.recordNo} · ${_ago(r.updatedAt)}', style: TextStyle(fontSize: 10.5, color: tokens.ink3)),
                          ],
                        ),
                      ),
                      StatusChip.forDocumentStatus(r.status),
                    ],
                  ),
                ),
              ),
          ] else if (inbox.isEmpty && canSeeRecords)
            const _Empty('Nothing on your desk right now.', icon: PhosphorIconsRegular.coffee),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Composition panels (from GET /dashboard/summary)
// ---------------------------------------------------------------------------

const _statusLabels = {
  'draft': 'Draft',
  'pending_approval': 'Pending approval',
  'approved': 'Approved',
  'rejected': 'Rejected',
  'declared_final': 'Declared final',
  'archived': 'Recycle bin',
  'disposed': 'Disposed',
};

Color _statusColor(PspfTokens t, String status) => switch (status) {
  'draft' => t.acc2,
  'pending_approval' => t.warn,
  'approved' => t.ok,
  'rejected' => t.bad,
  'declared_final' => t.acc,
  'archived' => t.ink3,
  _ => t.line2,
};

/// Donut of documents by status with an interactive legend.
class _StatusPanel extends StatefulWidget {
  const _StatusPanel({required this.docs});

  final DocumentStats docs;

  @override
  State<_StatusPanel> createState() => _StatusPanelState();
}

class _StatusPanelState extends State<_StatusPanel> {
  int? _touched;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final counts = widget.docs.byStatus.where((c) => c.total > 0).toList();
    final total = counts.fold<int>(0, (s, c) => s + c.total);
    final focus = _touched != null && _touched! < counts.length ? counts[_touched!] : null;

    return _Panel(
      title: 'Records by status',
      icon: PhosphorIconsRegular.chartPieSlice,
      subtitle: '$total records you can access',
      actionLabel: 'Repository',
      onAction: () => context.go(RoutePaths.repository),
      child: total == 0
          ? const _Empty('No documents yet.')
          : Column(
              children: [
                SizedBox(
                  width: 150,
                  height: 150,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 50,
                          startDegreeOffset: -90,
                          pieTouchData: PieTouchData(
                            touchCallback: (event, response) {
                              final index = response?.touchedSection?.touchedSectionIndex;
                              final next = event.isInterestedForInteractions && index != null && index >= 0 ? index : null;
                              if (next != _touched) setState(() => _touched = next);
                            },
                          ),
                          sections: [
                            for (var i = 0; i < counts.length; i++)
                              PieChartSectionData(
                                value: counts[i].total.toDouble(),
                                color: _statusColor(tokens, counts[i].label),
                                radius: _touched == i ? 22 : 17,
                                showTitle: false,
                              ),
                          ],
                        ),
                        duration: const Duration(milliseconds: 250),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${focus?.total ?? total}',
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: tokens.ink),
                          ),
                          Text(
                            focus == null ? 'total' : (_statusLabels[focus.label] ?? focus.label),
                            style: TextStyle(fontSize: 10.5, color: tokens.ink2),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                for (final c in counts)
                  _LegendRow(
                    color: _statusColor(tokens, c.label),
                    label: _statusLabels[c.label] ?? c.label,
                    value: c.total,
                    percent: total == 0 ? 0 : c.total / total,
                    highlighted: focus?.label == c.label,
                  ),
              ],
            ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.color, required this.label, required this.value, required this.percent, this.highlighted = false});

  final Color color;
  final String label;
  final int value;
  final double percent;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      color: highlighted ? tokens.surf2 : null,
      child: Row(
        children: [
          Container(width: 8, height: 8, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis),
          ),
          Text('$value', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          SizedBox(
            width: 42,
            child: Text(
              '${(percent * 100).round()}%',
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 11, color: tokens.ink3),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypesPanel extends StatelessWidget {
  const _TypesPanel({required this.types, required this.total});

  final List<CountItem> types;
  final int total;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final max = types.fold<int>(0, (m, c) => c.total > m ? c.total : m);
    final top = types.first;
    return _Panel(
      title: 'Document types',
      icon: PhosphorIconsRegular.stack,
      subtitle: total > 0 ? '${top.label} leads with ${(top.total / total * 100).round()}% of live records' : null,
      child: Column(
        children: [
          for (final t in types.take(7)) ...[
            Row(
              children: [
                Expanded(
                  child: Text(t.label, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis),
                ),
                Text('${t.total}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                SizedBox(
                  width: 40,
                  child: Text(
                    total == 0 ? '' : '${(t.total / total * 100).round()}%',
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 11, color: tokens.ink3),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            _Meter(fraction: max == 0 ? 0 : t.total / max, color: tokens.acc),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _StoragePanel extends StatelessWidget {
  const _StoragePanel({required this.storage});

  final StorageStats storage;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return _Panel(
      title: 'Storage by location',
      icon: PhosphorIconsRegular.hardDrives,
      subtitle: '${formatBytes(storage.usedBytes)} in ${storage.objectCount} objects',
      child: storage.locations.isEmpty
          ? const _Empty('No storage locations configured.')
          : Column(
              children: [
                for (final l in storage.locations) ...[
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: l.status == 'connected' ? tokens.ok : (l.status == 'error' ? tokens.bad : tokens.ink3),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          l.name,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (l.active) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          color: tokens.accT,
                          child: Text(
                            'ACTIVE',
                            style: TextStyle(fontSize: 9, letterSpacing: 0.4, color: tokens.accD, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                      const Spacer(),
                      Text(
                        l.capacityBytes > 0 ? '${(l.usedFraction * 100).toStringAsFixed(1)}%' : formatBytes(l.usedBytes),
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: tokens.ink2),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _Meter(
                    fraction: l.capacityBytes > 0 ? l.usedFraction : 0,
                    color: l.usedFraction > 0.9 ? tokens.bad : (l.usedFraction > 0.75 ? tokens.warn : tokens.acc),
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l.capacityBytes > 0 ? '${formatBytes(l.usedBytes)} of ${formatBytes(l.capacityBytes)}' : '${l.objectCount} objects · capacity not set',
                      style: TextStyle(fontSize: 10.5, color: tokens.ink3),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Team activity (audit / users roles only)
// ---------------------------------------------------------------------------

class _TeamPanel extends StatelessWidget {
  const _TeamPanel({required this.team});

  final TeamActivity team;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final max = team.topUsers.fold<int>(0, (m, u) => math.max(m, u.actions));
    return _Panel(
      title: 'Team activity · 30 days',
      icon: PhosphorIconsRegular.usersThree,
      subtitle: '${team.activeUsers30} of ${team.activeAccounts} accounts signed in',
      actionLabel: 'Audit',
      onAction: () => context.go('/audit'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (team.topUsers.isEmpty)
            const _Empty('No recorded activity in 30 days.')
          else
            for (final u in team.topUsers) ...[
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    color: tokens.accT,
                    child: Text(
                      u.name.split(' ').where((p) => p.isNotEmpty).take(2).map((p) => p[0]).join().toUpperCase(),
                      style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: tokens.accD),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(u.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        Text(
                          '${u.role ?? ''}${u.lastActiveAt != null ? ' · ${_ago(u.lastActiveAt)}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 10.5, color: tokens.ink3),
                        ),
                      ],
                    ),
                  ),
                  Text('${u.actions}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 4),
              _Meter(fraction: max == 0 ? 0 : u.actions / max, color: tokens.acc2, height: 4),
              const SizedBox(height: 9),
            ],
          if (team.lockedAccounts > 0 || team.accessDenials7 > 0) ...[
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.all(8),
              color: tokens.warn.withValues(alpha: 0.08),
              child: Row(
                children: [
                  Icon(PhosphorIconsRegular.lockKey, size: 14, color: tokens.warn),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${team.lockedAccounts} locked account${team.lockedAccounts == 1 ? '' : 's'} · ${team.accessDenials7} access denial${team.accessDenials7 == 1 ? '' : 's'} this week',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
