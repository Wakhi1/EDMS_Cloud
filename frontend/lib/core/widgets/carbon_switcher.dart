import 'package:flutter/material.dart';

import '../theme/pspf_tokens.dart';
import '../theme/ui_config.dart';
import 'compact_controls.dart';

/// Carbon "content switcher": a row of equal segments, the selected one
/// filled with the inverse colour. Our own build (rather than
/// flutter_carbon's CarbonContentSwitcher) so it sizes from the app's text
/// metrics and the configured control height and corner radius instead of
/// clipping labels.
class CarbonSwitcher<T> extends StatelessWidget {
  const CarbonSwitcher({super.key, required this.value, required this.options, required this.onChanged, this.expand = false});

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  /// Stretch segments to fill the available width.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final ui = context.ui;
    final height = compactControlHeight(context);
    final r = ui.inputRadius;
    final hover = ui.b('hoverEffects');

    Widget segment(int i) {
      final (v, label) = options[i];
      final selected = v == value;
      final first = i == 0;
      final last = i == options.length - 1;
      final radius = BorderRadius.horizontal(left: first ? r.topLeft : Radius.zero, right: last ? r.topRight : Radius.zero);
      final child = Material(
        color: selected ? tokens.ink : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          hoverColor: hover ? tokens.surf2 : Colors.transparent,
          onTap: selected ? null : () => onChanged(v),
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border(
                top: BorderSide(color: tokens.ink),
                bottom: BorderSide(color: tokens.ink),
                left: first ? BorderSide(color: tokens.ink) : BorderSide.none,
                right: BorderSide(color: last || selected || options[i + 1].$1 == value ? tokens.ink : tokens.line),
              ),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, height: 1.2, color: selected ? tokens.paper : tokens.ink2, fontWeight: selected ? FontWeight.w600 : FontWeight.w400),
            ),
          ),
        ),
      );
      return expand ? Expanded(child: child) : child;
    }

    return Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      children: [for (var i = 0; i < options.length; i++) segment(i)],
    );
  }
}
