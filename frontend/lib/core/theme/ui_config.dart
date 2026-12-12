import 'package:flutter/material.dart';

/// Granular, user-configurable UI settings (Settings → Appearance).
///
/// Every setting is declared once in [kUiFields] — its key, default, range
/// and the section it shows under — and the Appearance editor is generated
/// from that registry, so adding a knob is a one-line change here plus
/// wherever it's read. Values are stored as a flat JSON map in
/// `user_preferences.ui_config` (see backend/routes/settings.routes.js) and
/// validated against the registry on load, so a stale or hand-edited value
/// can never push the UI out of range.
///
/// Installed on [ThemeData.extensions] by AppTheme so any widget can read
/// it with `context.ui`.

enum UiFieldKind { slider, toggle, choice }

@immutable
class UiField {
  const UiField.slider(this.key, this.label, this.section, double this.defaultValue, this.min, this.max, {this.step = 1, this.unit = 'px', this.help})
      : kind = UiFieldKind.slider,
        options = const [];

  const UiField.toggle(this.key, this.label, this.section, bool this.defaultValue, {this.help})
      : kind = UiFieldKind.toggle,
        min = 0,
        max = 0,
        step = 0,
        unit = '',
        options = const [];

  const UiField.choice(this.key, this.label, this.section, String this.defaultValue, this.options, {this.help})
      : kind = UiFieldKind.choice,
        min = 0,
        max = 0,
        step = 0,
        unit = '';

  final String key;
  final String label;
  final UiSection section;
  final UiFieldKind kind;
  final Object defaultValue;
  final double min;
  final double max;
  final double step;
  final String unit;
  final String? help;

  /// (value, label) pairs for [UiFieldKind.choice].
  final List<(String, String)> options;

  /// Coerces a raw (possibly JSON-decoded, possibly stale) value into a valid
  /// one for this field, falling back to the default.
  Object sanitize(Object? raw) {
    switch (kind) {
      case UiFieldKind.slider:
        if (raw is! num) return defaultValue;
        final v = raw.toDouble().clamp(min, max);
        final snapped = step > 0 ? (min + ((v - min) / step).round() * step).clamp(min, max) : v;
        // Trim float noise (0.85 + 3 * 0.05 = 1.0000000000000002) so a
        // value equal to its default is recognised as one.
        return double.parse(snapped.toStringAsFixed(3));
      case UiFieldKind.toggle:
        return raw is bool ? raw : defaultValue;
      case UiFieldKind.choice:
        return raw is String && options.any((o) => o.$1 == raw) ? raw : defaultValue;
    }
  }
}

enum UiSection {
  theme('Design system', Icons.palette_outlined),
  type('Typography', Icons.text_fields),
  corners('Corners', Icons.rounded_corner),
  spacing('Spacing & density', Icons.space_bar),
  buttons('Buttons', Icons.smart_button_outlined),
  inputs('Inputs & fields', Icons.input),
  header('Header bar', Icons.web_asset),
  sideNav('Side navigation drawer', Icons.view_sidebar_outlined),
  overlays('Drawers, dialogs & menus', Icons.layers_outlined),
  tables('Tables & lists', Icons.table_rows_outlined),
  widgets('Widgets & cards', Icons.widgets_outlined),
  dashboard('Dashboard widgets', Icons.dashboard_customize_outlined),
  motion('Motion & performance', Icons.speed);

  const UiSection(this.label, this.icon);
  final String label;
  final IconData icon;
}

const _weights = [('300', 'Light'), ('400', 'Regular'), ('600', 'Semibold'), ('700', 'Bold')];

const kUiFields = <UiField>[
  // Design system
  UiField.choice('designSystem', 'Design system', UiSection.theme, 'carbon', [('carbon', 'IBM Carbon'), ('classic', 'Classic EDMS')],
      help: 'Carbon applies the IBM Carbon Design System palette and shell to every page.'),
  UiField.choice('carbonLight', 'Carbon light theme', UiSection.theme, 'g10', [('white', 'White'), ('g10', 'Gray 10')]),
  UiField.choice('carbonDark', 'Carbon dark theme', UiSection.theme, 'g100', [('g90', 'Gray 90'), ('g100', 'Gray 100')]),
  UiField.toggle('useBrandAccent', 'Use company brand colour as accent', UiSection.theme, true,
      help: 'Off: Carbon Blue 60 for buttons, links and selection.'),
  UiField.choice('iconSet', 'Navigation icons', UiSection.theme, 'carbon', [('carbon', 'Carbon'), ('phosphor', 'Phosphor')]),

  // Typography
  UiField.choice('fontFamily', 'Font', UiSection.type, 'IBM Plex Sans', [
    ('IBM Plex Sans', 'IBM Plex Sans'),
    ('Inter', 'Inter'),
    ('Roboto', 'Roboto'),
    ('Source Sans 3', 'Source Sans 3'),
    ('Source Serif 4', 'Source Serif 4'),
  ]),
  UiField.slider('fontScale', 'Text size', UiSection.type, 1.0, 0.85, 1.3, step: 0.05, unit: '×'),
  UiField.slider('pageTitleSize', 'Page title size', UiSection.type, 20, 14, 32),
  UiField.choice('headingWeight', 'Heading weight', UiSection.type, '600', _weights),

  // Corners
  UiField.slider('radiusButton', 'Buttons', UiSection.corners, 0, 0, 24),
  UiField.slider('radiusInput', 'Inputs & dropdowns', UiSection.corners, 0, 0, 16),
  UiField.slider('radiusCard', 'Cards, tiles & panels', UiSection.corners, 0, 0, 24),
  UiField.slider('radiusDialog', 'Dialogs', UiSection.corners, 0, 0, 28),
  UiField.slider('radiusMenu', 'Menus & popovers', UiSection.corners, 0, 0, 16),
  UiField.slider('radiusChip', 'Tags & status chips', UiSection.corners, 12, 0, 16),
  UiField.slider('radiusDrawer', 'Drawers', UiSection.corners, 0, 0, 24),
  UiField.slider('radiusTooltip', 'Tooltips & snackbars', UiSection.corners, 2, 0, 16),

  // Spacing & density
  UiField.choice('density', 'Density', UiSection.spacing, 'standard', [('compact', 'Compact'), ('standard', 'Standard'), ('comfortable', 'Comfortable')]),
  UiField.slider('pagePaddingH', 'Page padding (sides)', UiSection.spacing, 24, 0, 64),
  UiField.slider('pagePaddingV', 'Page padding (top/bottom)', UiSection.spacing, 16, 0, 48),
  UiField.slider('cardPadding', 'Card padding', UiSection.spacing, 16, 4, 32),
  UiField.slider('widgetGap', 'Gap between widgets', UiSection.spacing, 16, 0, 40),
  UiField.slider('borderWidth', 'Border width', UiSection.spacing, 1, 0, 3, step: 0.5),

  // Buttons
  UiField.slider('buttonHeight', 'Button height', UiSection.buttons, 40, 24, 64, help: 'Carbon: 32 small · 40 medium · 48 large'),
  UiField.slider('buttonPaddingH', 'Button side padding', UiSection.buttons, 16, 6, 40),
  UiField.choice('buttonWeight', 'Button text weight', UiSection.buttons, '400', _weights),
  UiField.slider('iconSize', 'Icon size', UiSection.buttons, 18, 12, 28),

  // Inputs
  UiField.choice('inputStyle', 'Field style', UiSection.inputs, 'carbon', [('carbon', 'Carbon (filled, bottom rule)'), ('outlined', 'Outlined box')]),
  UiField.slider('inputHeight', 'Field height', UiSection.inputs, 40, 28, 56),

  // Header
  UiField.choice('headerStyle', 'Header colour', UiSection.header, 'dark', [('dark', 'Dark (Carbon shell)'), ('light', 'Light'), ('brand', 'Brand colour')]),
  UiField.slider('headerHeight', 'Header height', UiSection.header, 48, 40, 72),
  UiField.toggle('headerAccentLine', 'Accent line under header', UiSection.header, false),
  UiField.toggle('headerShowSearch', 'Search box in header', UiSection.header, true),
  UiField.toggle('headerShowThemeToggle', 'Light/dark toggle in header', UiSection.header, true),

  // Side navigation drawer
  UiField.choice('sideNavMode', 'Desktop side nav', UiSection.sideNav, 'expanded', [('expanded', 'Expanded'), ('rail', 'Icon rail')]),
  UiField.choice('sideNavStyle', 'Side nav colour', UiSection.sideNav, 'light', [('light', 'Light'), ('dark', 'Dark')]),
  UiField.slider('sideNavWidth', 'Side nav width', UiSection.sideNav, 256, 180, 360),
  UiField.slider('navItemHeight', 'Item height', UiSection.sideNav, 32, 26, 52),
  UiField.slider('navIconSize', 'Item icon size', UiSection.sideNav, 16, 12, 24),
  UiField.slider('navSelectionBar', 'Selection bar width', UiSection.sideNav, 3, 0, 6),
  UiField.toggle('navShowGroupTitles', 'Show group titles', UiSection.sideNav, true),
  UiField.toggle('navShowUserCard', 'Show signed-in user at top', UiSection.sideNav, false),

  // Drawers, dialogs & menus
  UiField.slider('notificationsDrawerWidth', 'Notifications drawer width', UiSection.overlays, 360, 280, 560),
  UiField.slider('dialogElevation', 'Dialog shadow', UiSection.overlays, 6, 0, 24),
  UiField.slider('menuElevation', 'Menu shadow', UiSection.overlays, 4, 0, 16),

  // Tables & lists
  UiField.slider('tableRowHeight', 'Row height', UiSection.tables, 40, 24, 64, help: 'Carbon: 24 xs · 32 sm · 40 md · 48 lg · 64 xl'),
  UiField.slider('tableHeaderHeight', 'Header row height', UiSection.tables, 48, 28, 64),

  // Widgets & cards
  UiField.toggle('showCardBorders', 'Card borders', UiSection.widgets, true),
  UiField.slider('cardElevation', 'Card shadow', UiSection.widgets, 0, 0, 12),
  UiField.toggle('kpiAccentBar', 'Accent bar on KPI tiles', UiSection.widgets, false),
  UiField.slider('kpiValueSize', 'KPI value size', UiSection.widgets, 28, 18, 44),
  UiField.choice('progressStyle', 'Progress indicators', UiSection.widgets, 'both', [
    ('linear', 'Linear bar'),
    ('circular', 'Circle with percentage'),
    ('both', 'Circle and bar'),
  ], help: 'How uploads, OCR and document loading show progress'),
  UiField.toggle('progressShowBytes', 'Show sizes and speed on progress', UiSection.widgets, true),

  // Dashboard widgets
  UiField.toggle('dash.kpis', 'KPI strip', UiSection.dashboard, true),
  UiField.toggle('dash.attention', 'Needs attention', UiSection.dashboard, true),
  UiField.toggle('dash.activity', 'Activity · last 12 months', UiSection.dashboard, true),
  UiField.toggle('dash.workflow', 'Workflow performance', UiSection.dashboard, true),
  UiField.toggle('dash.governance', 'Records governance', UiSection.dashboard, true),
  UiField.toggle('dash.myWork', 'My work', UiSection.dashboard, true),
  UiField.toggle('dash.status', 'Records by status', UiSection.dashboard, true),
  UiField.toggle('dash.types', 'Document types', UiSection.dashboard, true),
  UiField.toggle('dash.storage', 'Storage by location', UiSection.dashboard, true),
  UiField.toggle('dash.team', 'Team activity', UiSection.dashboard, true),

  // Motion & performance
  UiField.toggle('animations', 'Page transitions & animations', UiSection.motion, true,
      help: 'Turn off for snappier navigation on slow machines.'),
  UiField.toggle('hoverEffects', 'Hover highlights', UiSection.motion, true),
];

final Map<String, UiField> kUiFieldsByKey = {for (final f in kUiFields) f.key: f};

/// Starting points offered above the editor; each only overrides what it lists.
const kUiPresets = <String, (String, Map<String, Object>)>{
  'carbon': ('IBM Carbon (default)', {}),
  'carbonCompact': (
    'Carbon compact',
    {
      'density': 'compact',
      'buttonHeight': 32.0,
      'inputHeight': 32.0,
      'tableRowHeight': 32.0,
      'tableHeaderHeight': 40.0,
      'navItemHeight': 28.0,
      'pagePaddingH': 16.0,
      'pagePaddingV': 12.0,
      'cardPadding': 12.0,
      'widgetGap': 12.0,
      'fontScale': 0.95,
    },
  ),
  'soft': (
    'Soft rounded',
    {
      'radiusButton': 8.0,
      'radiusInput': 6.0,
      'radiusCard': 10.0,
      'radiusDialog': 14.0,
      'radiusMenu': 8.0,
      'radiusDrawer': 12.0,
      'radiusTooltip': 6.0,
      'cardElevation': 1.0,
      'headerStyle': 'light',
      'inputStyle': 'outlined',
      'fontFamily': 'Inter',
    },
  ),
  'classic': (
    'Classic EDMS',
    {
      'designSystem': 'classic',
      'fontFamily': 'Source Serif 4',
      'iconSet': 'phosphor',
      'radiusChip': 0.0,
      'headerAccentLine': true,
      'inputStyle': 'outlined',
      'kpiAccentBar': true,
      'buttonHeight': 36.0,
      'inputHeight': 34.0,
      'tableRowHeight': 34.0,
      'tableHeaderHeight': 36.0,
      'sideNavWidth': 212.0,
      'headingWeight': '700',
      'buttonWeight': '600',
    },
  ),
};

@immutable
class UiConfig extends ThemeExtension<UiConfig> {
  const UiConfig([this._values = const {}]);

  /// Builds a config from stored JSON, dropping unknown keys and coercing
  /// every known one into range.
  factory UiConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const UiConfig();
    final values = <String, Object>{};
    for (final entry in json.entries) {
      final field = kUiFieldsByKey[entry.key];
      if (field == null) continue;
      final v = field.sanitize(entry.value);
      if (v != field.defaultValue) values[entry.key] = v;
    }
    return UiConfig(values);
  }

  /// Only the values that differ from the defaults.
  final Map<String, Object> _values;

  Map<String, Object> toJson() => Map.of(_values);

  bool get isDefault => _values.isEmpty;

  Object value(String key) => _values[key] ?? kUiFieldsByKey[key]!.defaultValue;
  double d(String key) => (value(key) as num).toDouble();
  bool b(String key) => value(key) as bool;
  String s(String key) => value(key) as String;

  UiConfig withValue(String key, Object v) {
    final field = kUiFieldsByKey[key]!;
    final next = Map.of(_values);
    final clean = field.sanitize(v);
    if (clean == field.defaultValue) {
      next.remove(key);
    } else {
      next[key] = clean;
    }
    return UiConfig(next);
  }

  UiConfig withPreset(String presetKey) => UiConfig.fromJson(kUiPresets[presetKey]?.$2 ?? const {});

  // ---- Typed accessors ----------------------------------------------------

  bool get isCarbon => s('designSystem') == 'carbon';
  String get fontFamily => s('fontFamily');
  double get fontScale => d('fontScale');
  bool get carbonIcons => s('iconSet') == 'carbon';
  FontWeight get headingWeight => _weight(s('headingWeight'));
  FontWeight get buttonWeight => _weight(s('buttonWeight'));

  VisualDensity get visualDensity => switch (s('density')) {
        'compact' => VisualDensity.compact,
        'comfortable' => VisualDensity.comfortable,
        _ => VisualDensity.standard,
      };

  BorderRadius radius(String key) => BorderRadius.circular(d(key));
  BorderRadius get cardRadius => radius('radiusCard');
  BorderRadius get buttonRadius => radius('radiusButton');
  BorderRadius get inputRadius => radius('radiusInput');
  BorderRadius get chipRadius => radius('radiusChip');

  /// Clip for rounded card containers (none when square, to skip the cost).
  Clip get cardClip => d('radiusCard') > 0 ? Clip.antiAlias : Clip.none;

  double get borderWidth => d('borderWidth');
  double get cardPadding => d('cardPadding');
  double get gap => d('widgetGap');
  double get buttonHeight => d('buttonHeight');
  double get inputHeight => d('inputHeight');
  double get iconSize => d('iconSize');

  EdgeInsets get pagePadding => EdgeInsets.symmetric(horizontal: d('pagePaddingH'), vertical: d('pagePaddingV'));

  bool dashboardShows(String widget) => b('dash.$widget');

  static FontWeight _weight(String w) => switch (w) {
        '300' => FontWeight.w300,
        '600' => FontWeight.w600,
        '700' => FontWeight.w700,
        _ => FontWeight.w400,
      };

  /// Border for a card/panel/widget surface.
  Border cardBorder(Color color) =>
      b('showCardBorders') && borderWidth > 0 ? Border.all(color: color, width: borderWidth) : const Border();

  /// The standard card/panel/tile decoration used by hand-built surfaces.
  BoxDecoration cardDecoration({required Color color, required Color border, Color? shadow}) {
    final elevation = d('cardElevation');
    return BoxDecoration(
      color: color,
      border: cardBorder(border),
      borderRadius: cardRadius,
      boxShadow: elevation > 0
          ? [BoxShadow(color: (shadow ?? Colors.black).withValues(alpha: 0.12), blurRadius: elevation * 2, offset: Offset(0, elevation / 2))]
          : null,
    );
  }

  @override
  UiConfig copyWith() => this;

  @override
  UiConfig lerp(ThemeExtension<UiConfig>? other, double t) => other is UiConfig && t >= 0.5 ? other : this;

  @override
  bool operator ==(Object other) {
    if (other is! UiConfig || other._values.length != _values.length) return false;
    for (final e in _values.entries) {
      if (other._values[e.key] != e.value) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAllUnordered(_values.entries.map((e) => Object.hash(e.key, e.value)));
}

extension UiConfigContext on BuildContext {
  /// The active [UiConfig] (defaults if the theme somehow lacks one).
  UiConfig get ui => Theme.of(this).extension<UiConfig>() ?? const UiConfig();
}
