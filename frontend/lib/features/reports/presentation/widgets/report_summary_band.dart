import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/models/reports_summary.dart';
import '../../../../core/theme/pspf_tokens.dart';
import '../../../../core/theme/ui_config.dart';
import '../../../../core/utils/format_bytes.dart';
import '../../providers/reports_providers.dart';

final _dateFormat = DateFormat('yyyy-MM-dd');
final _displayFormat = DateFormat('d MMM yyyy');

/// One-click date ranges. Each sets from/to on the shared filters, which
/// also turns on the previous-period comparison (it needs a full range).
class ReportDatePresets extends ConsumerWidget {
  const ReportDatePresets({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final filters = ref.watch(reportsFiltersProvider);
    final today = DateTime.now();
    final presets = <(String, DateTime?, DateTime?)>[
      ('7 days', today.subtract(const Duration(days: 6)), today),
      ('30 days', today.subtract(const Duration(days: 29)), today),
      ('90 days', today.subtract(const Duration(days: 89)), today),
      ('This year', DateTime(today.year), today),
      ('12 months', DateTime(today.year - 1, today.month, today.day + 1), today),
      ('All time', null, null),
    ];

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (label, from, to) in presets)
          Builder(
            builder: (context) {
              final fromStr = from == null ? null : _dateFormat.format(from);
              final toStr = to == null ? null : _dateFormat.format(to);
              final selected = filters.from == fromStr && filters.to == toStr;
              return InkWell(
                onTap: () => ref.read(reportsFiltersProvider.notifier).state = filters.copyWith(from: () => fromStr, to: () => toStr),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: selected ? tokens.accT : tokens.surf,
                    border: Border.all(color: selected ? tokens.acc : tokens.line),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(fontSize: 11.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? tokens.accD : tokens.ink2),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

/// Headline KPIs for the current filters, each compared with the previous
/// equal-length period when a full date range is set, then the generated
/// key findings that say what the numbers mean.
class ReportSummaryBand extends ConsumerWidget {
  const ReportSummaryBand({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final async = ref.watch(reportsSummaryProvider);
    final summary = async.valueOrNull;

    if (summary == null) {
      return Container(clipBehavior: context.ui.cardClip, 
        height: 96,
        alignment: Alignment.center,
        decoration: BoxDecoration(borderRadius: context.ui.cardRadius, 
          color: tokens.surf,
          border: context.ui.cardBorder(tokens.line),
        ),
        child: async.hasError
            ? Text(async.error is ApiException ? (async.error as ApiException).message : '${async.error}', style: TextStyle(color: tokens.ink2))
            : const CircularProgressIndicator(),
      );
    }

    final c = summary.current;
    final p = summary.previous;
    final decided = c.approved + c.rejected;
    final kpis = <_ReportKpi>[
      _ReportKpi('Records', '${c.records}', current: c.records.toDouble(), previous: p?.records.toDouble()),
      _ReportKpi('Live', '${c.live}', current: c.live.toDouble(), previous: p?.live.toDouble()),
      _ReportKpi('Pages', '${c.pages}', current: c.pages.toDouble(), previous: p?.pages.toDouble()),
      _ReportKpi('Volume', formatBytes(c.bytes), current: c.bytes.toDouble(), previous: p?.bytes.toDouble()),
      _ReportKpi('In approval', '${c.pendingApproval}', current: c.pendingApproval.toDouble(), previous: p?.pendingApproval.toDouble(), lowerIsBetter: true),
      _ReportKpi('Approval rate', decided == 0 ? '—' : '${(c.approved / decided * 100).round()}%'),
      _ReportKpi(
        'Decision time',
        c.avgDecisionHours == null ? '—' : _duration(c.avgDecisionHours!),
        current: c.avgDecisionHours,
        previous: p?.avgDecisionHours,
        lowerIsBetter: true,
      ),
      _ReportKpi('Disposed', '${c.disposed}', current: c.disposed.toDouble(), previous: p?.disposed.toDouble()),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(clipBehavior: context.ui.cardClip, 
          decoration: BoxDecoration(borderRadius: context.ui.cardRadius, 
            color: tokens.surf,
            border: context.ui.cardBorder(tokens.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final perRow = constraints.maxWidth >= 1000 ? kpis.length : (constraints.maxWidth >= 560 ? 4 : 2);
                  final width = constraints.maxWidth / perRow;
                  return Wrap(
                    children: [
                      for (var i = 0; i < kpis.length; i++)
                        SizedBox(
                          width: width - (i % perRow == perRow - 1 ? 0.5 : 0),
                          child: _ReportKpiCell(kpi: kpis[i], divider: i % perRow != perRow - 1),
                        ),
                    ],
                  );
                },
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: tokens.surf2.withValues(alpha: 0.5),
                  border: Border(top: BorderSide(color: tokens.line)),
                ),
                child: Text(
                  summary.previousFrom != null
                      ? 'Change compared with the previous period, ${_displayFormat.format(DateTime.parse(summary.previousFrom!))} – ${_displayFormat.format(DateTime.parse(summary.previousTo!))}'
                      : 'Pick a date range to compare with the previous period',
                  style: TextStyle(fontSize: 10.5, color: tokens.ink3),
                ),
              ),
            ],
          ),
        ),
        if (summary.findings.isNotEmpty) ...[
          const SizedBox(height: 10),
          _FindingsPanel(findings: summary.findings),
        ],
      ],
    );
  }
}

String _duration(double hours) {
  if (hours < 1) return '< 1 h';
  if (hours < 24) return '${hours.toStringAsFixed(hours < 10 ? 1 : 0)} h';
  final days = hours / 24;
  return '${days.toStringAsFixed(days < 10 ? 1 : 0)} d';
}

class _ReportKpi {
  const _ReportKpi(this.label, this.value, {this.current, this.previous, this.lowerIsBetter = false});

  final String label;
  final String value;
  final double? current;
  final double? previous;
  final bool lowerIsBetter;

  /// Percent change, or null when there's nothing to compare against.
  double? get change {
    if (current == null || previous == null) return null;
    if (previous == 0) return current == 0 ? 0 : null;
    return (current! - previous!) / previous! * 100;
  }
}

class _ReportKpiCell extends StatelessWidget {
  const _ReportKpiCell({required this.kpi, required this.divider});

  final _ReportKpi kpi;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final change = kpi.change;
    final isNew = kpi.previous == 0 && (kpi.current ?? 0) > 0;
    Color? changeColor;
    if (change != null && change != 0) {
      final good = kpi.lowerIsBetter ? change < 0 : change > 0;
      changeColor = good ? tokens.ok : tokens.bad;
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        border: Border(right: divider ? BorderSide(color: tokens.line) : BorderSide.none, bottom: BorderSide(color: tokens.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            kpi.label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9.5, letterSpacing: 0.6, fontWeight: FontWeight.w700, color: tokens.ink2),
          ),
          const SizedBox(height: 4),
          Text(
            kpi.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: tokens.ink),
          ),
          const SizedBox(height: 2),
          if (isNew)
            Text('new this period', style: TextStyle(fontSize: 10.5, color: tokens.ok, fontWeight: FontWeight.w600))
          else if (change == null)
            Text(' ', style: TextStyle(fontSize: 10.5, color: tokens.ink3))
          else if (change == 0)
            Text('no change', style: TextStyle(fontSize: 10.5, color: tokens.ink3))
          else
            Row(
              children: [
                Icon(change > 0 ? PhosphorIconsBold.arrowUpRight : PhosphorIconsBold.arrowDownRight, size: 10, color: changeColor),
                const SizedBox(width: 2),
                Text(
                  '${change.abs().toStringAsFixed(change.abs() < 10 ? 1 : 0)}%',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: changeColor),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _FindingsPanel extends StatelessWidget {
  const _FindingsPanel({required this.findings});

  final List<Finding> findings;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    Color color(String s) => switch (s) {
      'critical' => tokens.bad,
      'warning' => tokens.warn,
      'positive' => tokens.ok,
      _ => tokens.info,
    };
    IconData icon(String s) => switch (s) {
      'critical' => PhosphorIconsFill.warningOctagon,
      'warning' => PhosphorIconsFill.warning,
      'positive' => PhosphorIconsFill.trendUp,
      _ => PhosphorIconsFill.lightbulb,
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(borderRadius: context.ui.cardRadius, 
        color: tokens.surf,
        border: context.ui.cardBorder(tokens.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(PhosphorIconsRegular.sparkle, size: 15, color: tokens.accD),
              const SizedBox(width: 6),
              const Text('Key findings', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              Text('generated from the data below · included in exports', style: TextStyle(fontSize: 11, color: tokens.ink3)),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoColumns = constraints.maxWidth >= 900;
              final width = twoColumns ? (constraints.maxWidth - 16) / 2 : constraints.maxWidth;
              return Wrap(
                spacing: 16,
                children: [
                  for (final f in findings)
                    SizedBox(
                      width: width,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 1),
                              child: Icon(icon(f.severity), size: 13, color: color(f.severity)),
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(f.text, style: const TextStyle(fontSize: 12, height: 1.35)),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
