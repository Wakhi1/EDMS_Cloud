import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../api/api_providers.dart';
import '../theme/pspf_tokens.dart';
import '../theme/ui_config.dart';

/// Carbon-style inline warning shown across the top of every page while the
/// server is unreachable. Explains that the data on screen is the last
/// saved copy and offers an immediate retry; disappears on its own once
/// any request gets through.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(connectivityProvider);
    final tokens = context.tokens;
    final ui = context.ui;
    final Widget content;
    if (status.online) {
      content = const SizedBox(width: double.infinity);
    } else {
      final since = status.servingCacheFrom;
      final detail = since == null
          ? 'Pages you have opened before are still available. Changes can\'t be saved until the connection is back.'
          : 'Showing data saved ${_when(since)}. Changes can\'t be saved until the connection is back.';
      content = Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: ui.pagePadding.left, vertical: 8),
        decoration: BoxDecoration(
          color: Color.lerp(tokens.paper, tokens.warn, 0.14),
          border: Border(left: BorderSide(color: tokens.warn, width: 3), bottom: BorderSide(color: tokens.line)),
        ),
        child: Row(
          children: [
            Icon(Icons.cloud_off_outlined, size: 18, color: tokens.ink),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: 'You\'re offline.  ', style: TextStyle(fontWeight: FontWeight.w600, color: tokens.ink)),
                  TextSpan(text: detail, style: TextStyle(color: tokens.ink2)),
                ]),
                style: const TextStyle(fontSize: 13, height: 1.3),
              ),
            ),
            const SizedBox(width: 12),
            status.checking
                ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: tokens.ink2))
                : TextButton(onPressed: status.retryNow, child: const Text('Retry now')),
          ],
        ),
      );
    }
    return AnimatedSize(
      duration: ui.b('animations') ? const Duration(milliseconds: 160) : Duration.zero,
      alignment: Alignment.topCenter,
      child: content,
    );
  }

  static String _when(DateTime t) {
    final now = DateTime.now();
    final sameDay = t.year == now.year && t.month == now.month && t.day == now.day;
    return sameDay ? 'at ${DateFormat.Hm().format(t)}' : 'on ${DateFormat('d MMM, HH:mm').format(t)}';
  }
}
