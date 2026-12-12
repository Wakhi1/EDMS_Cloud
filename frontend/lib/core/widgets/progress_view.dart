import 'package:flutter/material.dart';

import '../theme/pspf_tokens.dart';
import '../theme/ui_config.dart';
import '../utils/format_bytes.dart';

/// Progress shown the way Settings → Appearance → Widgets → "Progress
/// indicators" says: a linear bar, a circle with the percentage, or both.
/// [value] null = indeterminate (working, no measurable progress yet).
class ProgressView extends StatelessWidget {
  const ProgressView({
    super.key,
    required this.value,
    this.label,
    this.detail,
    this.color,
    this.compact = false,
    this.style,
  });

  /// 0..1, or null while the amount of work isn't known.
  final double? value;
  final String? label;

  /// Secondary line, e.g. "12.3 MB of 80 MB · 1.2 MB/s".
  final String? detail;
  final Color? color;

  /// Row-sized (Smart Upload rows): small circle, thin bar, single line.
  final bool compact;

  /// Overrides the appearance setting ('linear' | 'circular' | 'both').
  final String? style;

  /// "12.3 MB of 80 MB" for byte progress, honouring the "show sizes" setting.
  static String? bytesDetail(BuildContext context, int done, int? total, {double? bytesPerSecond}) {
    if (!context.ui.b('progressShowBytes')) return null;
    final parts = [
      total != null && total > 0 ? '${formatBytes(done)} of ${formatBytes(total)}' : formatBytes(done),
      if (bytesPerSecond != null && bytesPerSecond > 0) '${formatBytes(bytesPerSecond.round())}/s',
    ];
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final mode = style ?? context.ui.s('progressStyle');
    final c = color ?? tokens.acc;
    final v = value?.clamp(0.0, 1.0);
    final pct = v == null ? null : '${(v * 100).round()}%';
    final showCircle = mode == 'circular' || mode == 'both';
    final showBar = mode == 'linear' || mode == 'both';
    final circleSize = compact ? 26.0 : 56.0;

    final circle = SizedBox(
      width: circleSize,
      height: circleSize,
      child: Stack(alignment: Alignment.center, children: [
        SizedBox.expand(
          child: CircularProgressIndicator(
            value: v,
            strokeWidth: compact ? 3 : 5,
            color: c,
            backgroundColor: c.withValues(alpha: 0.15),
          ),
        ),
        if (pct != null) Text(pct, style: TextStyle(fontSize: compact ? 8.5 : 13, fontWeight: FontWeight.w700, color: tokens.ink)),
      ]),
    );
    final bar = ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: LinearProgressIndicator(value: v, minHeight: compact ? 4 : 6, color: c, backgroundColor: c.withValues(alpha: 0.15)),
    );
    final text = [
      if (label != null) Text(label!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: compact ? 11.5 : 13, fontWeight: FontWeight.w600, color: tokens.ink)),
      if (detail != null) Text(detail!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: compact ? 10.5 : 11.5, color: tokens.ink2)),
    ];

    if (compact) {
      return Row(children: [
        if (showCircle) ...[circle, const SizedBox(width: 8)],
        Expanded(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            ...text,
            if (showBar) ...[const SizedBox(height: 3), bar] else if (!showCircle && pct != null) Text(pct),
          ]),
        ),
      ]);
    }
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (showCircle) ...[circle, const SizedBox(height: 10)],
      ...text,
      if (showBar) ...[const SizedBox(height: 8), SizedBox(width: 280, child: bar)],
    ]);
  }
}
