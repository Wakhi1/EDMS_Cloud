import 'package:flutter/material.dart';
import 'package:flutter_carbon/flutter_carbon.dart';

import '../theme/pspf_tokens.dart';
import '../theme/ui_config.dart';

/// Shared dense building blocks for list/management screens (Reports, Audit,
/// Settings…): a Carbon-style page header, and small filter controls that
/// line up with each other. Sizes and corners follow Settings → Appearance
/// ([UiConfig]); by default they match Carbon's "sm" (32px) control size.

/// Height of the dense toolbar controls: Carbon "sm" by default, following
/// the configured field height.
double compactControlHeight(BuildContext context) => (context.ui.inputHeight - 8).clamp(26.0, 48.0);

/// Carbon page header: breadcrumb above the title, actions on the right.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.breadcrumb, this.actions = const []});

  final String title;

  /// "Section / Page" — split on " / " into breadcrumb items.
  final String? breadcrumb;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final ui = context.ui;
    final crumbs = breadcrumb?.split(' / ').where((c) => c.trim().isNotEmpty).toList() ?? const <String>[];

    final Widget? crumbWidget = crumbs.isEmpty
        ? null
        : ui.isCarbon && context.carbonOrNull != null
            ? CarbonBreadcrumb(
                size: CarbonBreadcrumbSize.small,
                items: [
                  for (var i = 0; i < crumbs.length; i++) CarbonBreadcrumbItem(label: crumbs[i], isCurrent: i == crumbs.length - 1),
                ],
              )
            : Text(breadcrumb!, style: TextStyle(fontSize: 11, color: tokens.ink3));

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (ui.isCarbon && crumbWidget != null) ...[crumbWidget, const SizedBox(height: 4)],
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              if (!ui.isCarbon && crumbWidget != null) crumbWidget,
            ],
          ),
        ),
        for (var i = 0; i < actions.length; i++) ...[if (i > 0) const SizedBox(width: 8), actions[i]],
      ],
    );
  }
}

/// Field decoration for the dense controls: Carbon's filled field with a
/// bottom rule, or an outlined box (Settings → Appearance → Field style).
BoxDecoration compactFieldDecoration(BuildContext context, {bool focused = false}) {
  final tokens = context.tokens;
  final ui = context.ui;
  final carbon = context.carbonOrNull;
  final carbonFields = ui.s('inputStyle') == 'carbon';
  final fill = ui.isCarbon && carbon != null ? carbon.layer.field02 : tokens.surf;
  if (carbonFields) {
    return BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.only(topLeft: ui.inputRadius.topLeft, topRight: ui.inputRadius.topRight),
      border: Border(bottom: BorderSide(color: focused ? tokens.acc : tokens.line2)),
    );
  }
  return BoxDecoration(
    color: fill,
    borderRadius: ui.inputRadius,
    border: Border.all(color: focused ? tokens.acc : tokens.line2, width: ui.borderWidth.clamp(0.5, 3)),
  );
}

/// Dense dropdown with an optional inline label.
class CompactSelect<T> extends StatelessWidget {
  const CompactSelect({super.key, required this.value, required this.items, required this.onChanged, this.label, this.hint, this.width});

  final T value;
  final List<(T, String)> items;
  final ValueChanged<T?>? onChanged;
  final String? label;
  final String? hint;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final hasValue = items.any((i) => i.$1 == value);
    return Container(
      width: width,
      height: compactControlHeight(context),
      padding: const EdgeInsets.only(left: 10, right: 4),
      decoration: compactFieldDecoration(context),
      child: Row(
        children: [
          if (label != null) ...[Text(label!, style: TextStyle(fontSize: 12, color: tokens.ink3)), const SizedBox(width: 6)],
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<T>(
                value: hasValue ? value : null,
                isExpanded: true,
                isDense: true,
                iconSize: 18,
                borderRadius: context.ui.radius('radiusMenu'),
                dropdownColor: tokens.surf,
                hint: Text(hint ?? 'All', style: TextStyle(fontSize: 13, color: tokens.ink3)),
                style: (Theme.of(context).textTheme.bodyMedium ?? const TextStyle()).copyWith(fontSize: 13, color: tokens.ink),
                items: [for (final (v, text) in items) DropdownMenuItem<T>(value: v, child: Text(text, overflow: TextOverflow.ellipsis))],
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dense button with an optional leading icon; [busy] shows a spinner.
/// Primary = Carbon primary; otherwise Carbon tertiary (accent outline) —
/// or a neutral outline in the classic design.
class CompactButton extends StatefulWidget {
  const CompactButton({super.key, required this.label, required this.onPressed, this.icon, this.busy = false, this.primary = false});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;
  final bool primary;

  @override
  State<CompactButton> createState() => _CompactButtonState();
}

class _CompactButtonState extends State<CompactButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final ui = context.ui;
    final hover = _hover && ui.b('hoverEffects') && widget.onPressed != null;
    final onAcc = tokens.acc.computeLuminance() > 0.5 ? Colors.black : Colors.white;

    final Color bg;
    final Color fg;
    final Color border;
    if (widget.primary) {
      bg = hover ? Color.lerp(tokens.acc, Colors.black, 0.12)! : tokens.acc;
      fg = onAcc;
      border = bg;
    } else if (ui.isCarbon) {
      bg = hover ? tokens.acc : Colors.transparent;
      fg = hover ? onAcc : tokens.accD;
      border = tokens.acc;
    } else {
      bg = hover ? tokens.surf2 : tokens.surf;
      fg = tokens.ink;
      border = tokens.line2;
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: InkWell(
        onTap: widget.busy ? null : widget.onPressed,
        borderRadius: ui.buttonRadius,
        hoverColor: Colors.transparent,
        child: Opacity(
          opacity: widget.onPressed == null ? 0.5 : 1,
          child: Container(
            height: compactControlHeight(context),
            padding: EdgeInsets.symmetric(horizontal: (ui.d('buttonPaddingH') * 0.75).clamp(8, 32)),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: ui.buttonRadius,
              border: Border.all(color: border, width: ui.borderWidth.clamp(1, 3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.busy)
                  SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
                else if (widget.icon != null)
                  Icon(widget.icon, size: 15, color: fg),
                if (widget.busy || widget.icon != null) const SizedBox(width: 6),
                Text(widget.label, style: TextStyle(fontSize: 13, color: fg, fontWeight: ui.buttonWeight)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dense search box that submits on Enter.
class CompactSearchField extends StatelessWidget {
  const CompactSearchField({super.key, required this.controller, required this.onSubmitted, this.hint = 'Search…', this.width = 220});

  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;
  final String hint;
  final double width;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final ui = context.ui;
    return SizedBox(
      width: width,
      height: compactControlHeight(context),
      child: TextField(
        controller: controller,
        style: const TextStyle(fontSize: 13),
        textAlignVertical: TextAlignVertical.center,
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
          hintStyle: TextStyle(fontSize: 13, color: tokens.ink3),
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          prefixIcon: Icon(ui.carbonIcons ? CarbonIcons.search : Icons.search, size: 16, color: tokens.ink3),
          prefixIconConstraints: const BoxConstraints(minWidth: 32),
        ),
        onSubmitted: onSubmitted,
      ),
    );
  }
}
