import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_carbon/flutter_carbon.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/pspf_tokens.dart';
import '../../../../core/theme/theme_mode_provider.dart';
import '../../../../core/theme/ui_config.dart';
import '../../../../core/theme/ui_config_provider.dart';
import '../../../../core/widgets/carbon_switcher.dart';
import '../../../../core/widgets/compact_controls.dart';
import '../../../../core/widgets/status_chip.dart';

/// Settings → Appearance: every knob in [kUiFields], grouped by section,
/// generated from the registry. Changes apply to the whole app instantly
/// and are saved to the user's preferences (debounced).
class AppearanceSettingsTab extends ConsumerStatefulWidget {
  const AppearanceSettingsTab({super.key, this.footer});

  /// Extra content under the editor (the admin-only brand colours).
  final Widget? footer;

  @override
  ConsumerState<AppearanceSettingsTab> createState() => _AppearanceSettingsTabState();
}

class _AppearanceSettingsTabState extends ConsumerState<AppearanceSettingsTab> {
  final _search = TextEditingController();
  String _query = '';
  final _open = <UiSection>{UiSection.theme};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _export(UiConfig config) async {
    await Clipboard.setData(ClipboardData(text: const JsonEncoder.withIndent('  ').convert(config.toJson())));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Appearance settings copied to the clipboard.')));
  }

  Future<void> _import() async {
    final controller = TextEditingController();
    final json = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) {
        String? error;
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('Import appearance settings'),
            content: SizedBox(
              width: 460,
              child: TextField(
                controller: controller,
                maxLines: 10,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                decoration: InputDecoration(hintText: 'Paste the JSON copied from "Export"', errorText: error),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              FilledButton(
                onPressed: () {
                  try {
                    final decoded = jsonDecode(controller.text);
                    if (decoded is! Map<String, dynamic>) throw const FormatException();
                    Navigator.pop(context, decoded);
                  } catch (_) {
                    setState(() => error = 'That isn\'t valid appearance JSON.');
                  }
                },
                child: const Text('Import'),
              ),
            ],
          ),
        );
      },
    );
    controller.dispose();
    if (json != null) ref.read(uiConfigProvider.notifier).replace(json);
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(uiConfigProvider);
    final notifier = ref.read(uiConfigProvider.notifier);
    final mode = ref.watch(themeModeProvider);
    final tokens = context.tokens;
    final wide = MediaQuery.sizeOf(context).width >= 1280;
    final q = _query.trim().toLowerCase();

    final sections = <Widget>[];
    for (final section in UiSection.values) {
      final fields = kUiFields
          .where((f) => f.section == section)
          .where((f) => q.isEmpty || f.label.toLowerCase().contains(q) || section.label.toLowerCase().contains(q))
          .toList();
      if (fields.isEmpty) continue;
      final modified = fields.where((f) => config.value(f.key) != f.defaultValue).length;
      sections.add(
        _SectionCard(
          section: section,
          modified: modified,
          expanded: q.isNotEmpty || _open.contains(section),
          onToggle: () => setState(() => _open.contains(section) ? _open.remove(section) : _open.add(section)),
          onReset: modified == 0 ? null : () => notifier.resetSection(section),
          children: [for (final f in fields) _FieldRow(field: f, value: config.value(f.key), onChanged: (v) => notifier.set(f.key, v))],
        ),
      );
    }

    final editor = ListView(
      padding: EdgeInsets.zero,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Theme', style: TextStyle(fontSize: 12, color: tokens.ink2)),
                const SizedBox(height: 4),
                SizedBox(
                  width: 300,
                  child: CarbonSwitcher<ThemeMode>(
                    expand: true,
                    value: mode,
                    onChanged: (m) => ref.read(themeModeProvider.notifier).setMode(m),
                    options: const [(ThemeMode.system, 'System'), (ThemeMode.light, 'Light'), (ThemeMode.dark, 'Dark')],
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Start from a preset', style: TextStyle(fontSize: 12, color: tokens.ink2)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final e in kUiPresets.entries) CompactButton(label: e.value.$1, onPressed: () => notifier.applyPreset(e.key)),
                  ],
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: CompactSearchField(
                controller: _search,
                width: double.infinity,
                hint: 'Find a setting (e.g. radius, drawer, button)…',
                onSubmitted: (v) => setState(() => _query = v),
              ),
            ),
            const SizedBox(width: 8),
            CompactButton(label: 'Export', icon: CarbonIcons.copy, onPressed: () => _export(config)),
            const SizedBox(width: 6),
            CompactButton(label: 'Import', icon: CarbonIcons.upload, onPressed: _import),
            const SizedBox(width: 6),
            CompactButton(label: 'Reset all', icon: CarbonIcons.reset, onPressed: config.isDefault ? null : notifier.resetAll),
          ],
        ),
        // Live filtering as you type, not only on Enter.
        _SearchListener(controller: _search, onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: 12),
        ...sections,
        if (sections.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text('No setting matches "$_query".', style: TextStyle(color: tokens.ink3)),
          ),
        if (widget.footer != null) ...[const SizedBox(height: 28), widget.footer!],
        const SizedBox(height: 24),
      ],
    );

    if (!wide) return editor;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: editor),
        const SizedBox(width: 16),
        const SizedBox(width: 340, child: SingleChildScrollView(child: _LivePreview())),
      ],
    );
  }
}

class _SearchListener extends StatefulWidget {
  const _SearchListener({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  State<_SearchListener> createState() => _SearchListenerState();
}

class _SearchListenerState extends State<_SearchListener> {
  String _last = '';

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onText);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    super.dispose();
  }

  void _onText() {
    if (widget.controller.text == _last) return;
    _last = widget.controller.text;
    widget.onChanged(_last);
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.section,
    required this.modified,
    required this.expanded,
    required this.onToggle,
    required this.onReset,
    required this.children,
  });

  final UiSection section;
  final int modified;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback? onReset;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final ui = context.ui;
    return Container(
      margin: const EdgeInsets.only(bottom: 1),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: tokens.line))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Carbon accordion header.
          InkWell(
            onTap: onToggle,
            child: SizedBox(
              height: 44,
              child: Row(
                children: [
                  const SizedBox(width: 4),
                  Icon(section.icon, size: 18, color: tokens.ink2),
                  const SizedBox(width: 12),
                  Text(section.label, style: const TextStyle(fontSize: 14)),
                  if (modified > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                      decoration: BoxDecoration(color: tokens.acc, borderRadius: ui.chipRadius),
                      child: Text('$modified changed', style: TextStyle(fontSize: 11, color: tokens.acc.computeLuminance() > 0.5 ? Colors.black : Colors.white)),
                    ),
                  ],
                  const Spacer(),
                  if (onReset != null && expanded) TextButton(onPressed: onReset, child: const Text('Reset section')),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
                    duration: ui.b('animations') ? const Duration(milliseconds: 150) : Duration.zero,
                    child: Icon(CarbonIcons.chevronDown, size: 16, color: tokens.ink2),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(34, 0, 8, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
            ),
        ],
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({required this.field, required this.value, required this.onChanged});

  final UiField field;
  final Object value;
  final ValueChanged<Object> onChanged;

  String _format(double v) {
    if (field.unit == '×') return '${v.toStringAsFixed(2)}×';
    final text = v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
    return '$text ${field.unit}';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final changed = value != field.defaultValue;

    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(field.label, style: TextStyle(fontSize: 13, color: tokens.ink, fontWeight: changed ? FontWeight.w600 : FontWeight.w400))),
            if (changed)
              Tooltip(
                message: 'Reset to default',
                child: InkWell(
                  onTap: () => onChanged(field.defaultValue),
                  child: Padding(padding: const EdgeInsets.all(4), child: Icon(CarbonIcons.reset, size: 13, color: tokens.ink3)),
                ),
              ),
          ],
        ),
        if (field.help != null) Text(field.help!, style: TextStyle(fontSize: 11.5, color: tokens.ink3)),
      ],
    );

    final Widget control = switch (field.kind) {
      UiFieldKind.toggle => Align(
          alignment: Alignment.centerRight,
          child: CarbonToggle(
            value: value as bool,
            onChanged: (v) => onChanged(v),
            size: CarbonToggleSize.small,
            hideLabel: true,
          ),
        ),
      UiFieldKind.slider => Row(
          children: [
            Expanded(
              child: Slider(
                value: (value as double).clamp(field.min, field.max),
                min: field.min,
                max: field.max,
                divisions: field.step > 0 ? ((field.max - field.min) / field.step).round() : null,
                label: _format(value as double),
                onChanged: (v) => onChanged(v),
              ),
            ),
            SizedBox(
              width: 58,
              child: Text(_format(value as double), textAlign: TextAlign.right, style: TextStyle(fontSize: 12.5, color: tokens.ink2, fontFeatures: const [FontFeature.tabularFigures()])),
            ),
          ],
        ),
      UiFieldKind.choice when field.options.length <= 3 => Align(
          alignment: Alignment.centerRight,
          child: CarbonSwitcher<String>(
            value: value as String,
            onChanged: (v) => onChanged(v),
            options: field.options,
          ),
        ),
      UiFieldKind.choice => Align(
          alignment: Alignment.centerRight,
          child: CompactSelect<String>(
            width: 240,
            value: value as String,
            items: field.options,
            onChanged: (v) => v == null ? null : onChanged(v),
          ),
        ),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth < 520) {
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [label, const SizedBox(height: 4), control]);
          }
          return Row(
            children: [
              Expanded(flex: 5, child: label),
              const SizedBox(width: 16),
              Expanded(flex: 6, child: control),
            ],
          );
        },
      ),
    );
  }
}

/// A small sample of the main building blocks, rendered with the live
/// theme, so the effect of each setting is visible without leaving the page.
class _LivePreview extends StatelessWidget {
  const _LivePreview();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final ui = context.ui;
    final headerH = ui.d('headerHeight') * 0.75;

    return Container(
      clipBehavior: ui.cardClip,
      decoration: ui.cardDecoration(color: tokens.paper, border: tokens.line),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: headerH,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: tokens.bar, border: Border(bottom: BorderSide(color: tokens.barLine, width: ui.b('headerAccentLine') ? 2 : 1))),
            child: Row(
              children: [
                Icon(CarbonIcons.menu, size: 16, color: tokens.barInk),
                const SizedBox(width: 10),
                Text('Preview', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: tokens.barInk)),
                const Spacer(),
                Icon(CarbonIcons.notification, size: 16, color: tokens.barInk),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.all((ui.d('pagePaddingH') / 2).clamp(8, 24)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const PageHeader(title: 'Records', breadcrumb: 'Work / Records'),
                SizedBox(height: ui.gap),
                Container(
                  padding: EdgeInsets.all(ui.cardPadding),
                  decoration: ui.cardDecoration(color: tokens.surf, border: tokens.line),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (ui.b('kpiAccentBar')) Container(height: 3, color: tokens.acc, margin: const EdgeInsets.only(bottom: 8)),
                      Text('Live records', style: TextStyle(fontSize: 12, color: tokens.ink2)),
                      Text('12,480', style: Theme.of(context).textTheme.displaySmall?.copyWith(fontSize: ui.d('kpiValueSize'))),
                      const SizedBox(height: 6),
                      const Wrap(spacing: 6, runSpacing: 6, children: [
                        StatusChip('approved', tone: StatusTone.ok),
                        StatusChip('pending', tone: StatusTone.warn),
                        StatusChip('rejected', tone: StatusTone.bad),
                      ]),
                    ],
                  ),
                ),
                SizedBox(height: ui.gap),
                const TextField(decoration: InputDecoration(labelText: 'Document title', hintText: 'e.g. Board minutes')),
                SizedBox(height: ui.gap * 0.75),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton(onPressed: () {}, child: const Text('Primary')),
                    OutlinedButton(onPressed: () {}, child: const Text('Tertiary')),
                    TextButton(onPressed: () {}, child: const Text('Ghost')),
                  ],
                ),
                SizedBox(height: ui.gap),
                Container(
                  clipBehavior: ui.cardClip,
                  decoration: ui.cardDecoration(color: tokens.surf, border: tokens.line),
                  child: Column(
                    children: [
                      Container(
                        height: ui.d('tableHeaderHeight'),
                        color: tokens.surf2,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        alignment: Alignment.centerLeft,
                        child: const Text('Name', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                      for (final (i, name) in const ['Policy 2026.pdf', 'Contract A-17.docx', 'Invoice 0042.pdf'].indexed)
                        Container(
                          height: ui.d('tableRowHeight'),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          alignment: Alignment.centerLeft,
                          decoration: BoxDecoration(
                            color: i == 1 ? tokens.sel : null,
                            border: Border(top: BorderSide(color: tokens.line)),
                          ),
                          child: Text(name, style: const TextStyle(fontSize: 13)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
