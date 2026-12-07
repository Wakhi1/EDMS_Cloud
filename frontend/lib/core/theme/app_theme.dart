import 'package:flutter/material.dart';
import 'package:flutter_carbon/flutter_carbon.dart';

import '../models/company_branding.dart';
import '../utils/hex_color.dart';
import 'app_typography.dart';
import 'carbon_tokens.dart';
import 'pspf_tokens.dart';
import 'ui_config.dart';

/// Builds the whole app's [ThemeData] from three inputs: the colour tokens
/// (IBM Carbon or the Classic EDMS palette), the deployment's company
/// branding, and the signed-in user's [UiConfig] (corner radii, sizes,
/// density, shell options — Settings → Appearance).
///
/// Every Material component is themed here rather than per-widget, and the
/// [PspfTokens], [UiConfig] and [CarbonThemeData] extensions are installed
/// so hand-built widgets and flutter_carbon widgets read the same values.
class AppTheme {
  const AppTheme._();

  static ThemeData light({CompanyBranding? branding, UiConfig ui = const UiConfig()}) => _forBrightness(Brightness.light, branding, ui);
  static ThemeData dark({CompanyBranding? branding, UiConfig ui = const UiConfig()}) => _forBrightness(Brightness.dark, branding, ui);

  static ThemeData _forBrightness(Brightness brightness, CompanyBranding? branding, UiConfig ui) {
    final carbon = CarbonTokens.carbonFor(brightness, ui);
    var tokens = ui.isCarbon
        ? CarbonTokens.tokensFor(carbon, brightness, ui)
        : (brightness == Brightness.dark ? PspfTokens.dark : PspfTokens.light);
    if (ui.b('useBrandAccent')) tokens = _brandedTokens(tokens, branding, ui);
    return _build(brightness, tokens, carbon, ui);
  }

  /// Re-tints the accent-family tokens (buttons, focus rings, selected
  /// states, the info colour) from this deployment's company branding —
  /// everything structural stays as designed, so a low-contrast brand
  /// colour can only affect the accent, never legibility.
  static PspfTokens _brandedTokens(PspfTokens base, CompanyBranding? branding, UiConfig ui) {
    final primary = parseHexColor(branding?.primaryColor);
    final secondary = parseHexColor(branding?.secondaryColor);
    final accent = parseHexColor(branding?.accentColor);
    if (primary == null && secondary == null && accent == null) return base;

    final brandHeader = ui.s('headerStyle') == 'brand';
    // On a dark page the "text" accent must be lighter and the tint darker
    // than the brand colour — the reverse of light mode — or tinted fills
    // end up near-white behind light text.
    final dark = base.paper.computeLuminance() < 0.2;
    return base.copyWith(
      acc: primary ?? base.acc,
      accD: primary != null ? _shiftLightness(primary, dark ? 0.12 : -0.12) : base.accD,
      accT: primary != null ? _tint(primary, base.paper, dark ? 0.22 : 0.18) : base.accT,
      barLine: primary != null && (ui.b('headerAccentLine') || brandHeader) ? primary : base.barLine,
      bar: primary != null && brandHeader ? primary : base.bar,
      acc2: secondary ?? base.acc2,
      info: accent ?? base.info,
    );
  }

  /// The brand colour faintly laid over the page background.
  static Color _tint(Color color, Color background, double amount) => Color.lerp(background, color, amount)!;

  static Color _shiftLightness(Color color, double amount) {
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
  }

  static Color _onColor(Color c) => c.computeLuminance() > 0.5 ? const Color(0xFF161616) : Colors.white;

  static ColorScheme _scheme(Brightness brightness, PspfTokens t) {
    return ColorScheme(
      brightness: brightness,
      primary: t.acc,
      onPrimary: _onColor(t.acc),
      primaryContainer: t.accT,
      onPrimaryContainer: t.ink,
      secondary: t.acc2,
      onSecondary: _onColor(t.acc2),
      tertiary: t.info,
      onTertiary: _onColor(t.info),
      error: t.bad,
      onError: _onColor(t.bad),
      surface: t.surf,
      onSurface: t.ink,
      surfaceContainerLowest: t.surf,
      surfaceContainerLow: t.surf,
      surfaceContainer: t.surf2,
      surfaceContainerHigh: t.surf2,
      surfaceContainerHighest: t.surf2,
      surfaceDim: t.surf3,
      surfaceTint: Colors.transparent,
      outline: t.line2,
      outlineVariant: t.line,
      onSurfaceVariant: t.ink2,
      inverseSurface: t.ink,
      onInverseSurface: t.paper,
      inversePrimary: t.accT,
    );
  }

  static ThemeData _build(Brightness brightness, PspfTokens tokens, CarbonThemeData carbon, UiConfig ui) {
    final scheme = _scheme(brightness, tokens);
    final textTheme = AppTypography.textTheme(tokens.ink, tokens.ink2, ui);
    final onAcc = _onColor(tokens.acc);
    final accHover = _shiftLightness(tokens.acc, brightness == Brightness.dark ? 0.06 : -0.08);
    final accActive = _shiftLightness(tokens.acc, brightness == Brightness.dark ? 0.12 : -0.16);
    final hover = ui.b('hoverEffects');
    final hoverFill = hover ? carbon.layer.layerHover01 : Colors.transparent;

    RoundedRectangleBorder shape(String radiusKey, {BorderSide side = BorderSide.none}) =>
        RoundedRectangleBorder(borderRadius: ui.radius(radiusKey), side: side);

    final buttonShape = WidgetStatePropertyAll(shape('radiusButton'));
    final buttonPadding = WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: ui.d('buttonPaddingH')));
    final buttonSize = WidgetStatePropertyAll(Size(48, ui.buttonHeight));
    final buttonText = WidgetStatePropertyAll(textTheme.labelLarge?.copyWith(fontWeight: ui.buttonWeight));
    final iconSize = WidgetStatePropertyAll(ui.iconSize);

    WidgetStateProperty<Color?> filledBg(Color base, Color hoverC, Color active) => WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.disabled)) return carbon.button.buttonDisabled;
          if (s.contains(WidgetState.pressed)) return active;
          if (s.contains(WidgetState.hovered) && hover) return hoverC;
          return base;
        });

    final primaryButton = ButtonStyle(
      shape: buttonShape,
      elevation: const WidgetStatePropertyAll(0),
      backgroundColor: filledBg(tokens.acc, accHover, accActive),
      foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? carbon.text.textOnColorDisabled : onAcc),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      padding: buttonPadding,
      minimumSize: buttonSize,
      textStyle: buttonText,
      iconSize: iconSize,
    );

    final fieldFill = ui.isCarbon ? carbon.layer.field02 : tokens.surf;
    final inputVPad = ((ui.inputHeight - 20) / 2).clamp(4.0, 20.0);
    final carbonFields = ui.s('inputStyle') == 'carbon';
    final r = ui.inputRadius;
    InputBorder idle(Color c) => carbonFields
        ? UnderlineInputBorder(borderRadius: BorderRadius.only(topLeft: r.topLeft, topRight: r.topRight), borderSide: BorderSide(color: c))
        : OutlineInputBorder(borderRadius: r, borderSide: BorderSide(color: c, width: ui.borderWidth.clamp(0.5, 3)));
    InputBorder focus(Color c) => OutlineInputBorder(borderRadius: r, borderSide: BorderSide(color: c, width: 2));

    final noTransitions = PageTransitionsTheme(builders: {
      for (final p in TargetPlatform.values) p: const _NoTransitionsBuilder(),
    });

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: tokens.paper,
      canvasColor: tokens.surf,
      cardColor: tokens.surf,
      dividerColor: tokens.line,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      fontFamily: textTheme.bodyMedium?.fontFamily,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: hoverFill,
      focusColor: tokens.accT,
      visualDensity: ui.visualDensity,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      pageTransitionsTheme: ui.b('animations') ? const PageTransitionsTheme() : noTransitions,
      extensions: [tokens, ui, carbon],
      iconTheme: IconThemeData(color: tokens.ink2, size: ui.iconSize),
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.bar,
        foregroundColor: tokens.barInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: ui.d('headerHeight'),
        titleTextStyle: textTheme.titleMedium?.copyWith(color: tokens.barInk, fontSize: 14, fontWeight: FontWeight.w600),
        iconTheme: IconThemeData(color: tokens.barInk, size: 20),
        actionsIconTheme: IconThemeData(color: tokens.barInk, size: 20),
        shape: Border(bottom: BorderSide(color: tokens.barLine, width: ui.b('headerAccentLine') ? 2 : 1)),
      ),
      cardTheme: CardThemeData(
        color: tokens.surf,
        surfaceTintColor: Colors.transparent,
        shape: shape('radiusCard', side: ui.b('showCardBorders') && ui.borderWidth > 0 ? BorderSide(color: tokens.line, width: ui.borderWidth) : BorderSide.none),
        elevation: ui.d('cardElevation'),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surf,
        surfaceTintColor: Colors.transparent,
        shape: shape('radiusDialog', side: ui.isCarbon ? BorderSide.none : BorderSide(color: tokens.line2)),
        elevation: ui.d('dialogElevation'),
        titleTextStyle: textTheme.titleLarge,
        barrierColor: ui.isCarbon ? (brightness == Brightness.dark ? const Color(0xB3161616) : const Color(0x80161616)) : null,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surf,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(ui.d('radiusDialog')))),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: tokens.surf,
        surfaceTintColor: Colors.transparent,
        shape: shape('radiusDialog', side: BorderSide(color: tokens.line)),
        elevation: ui.d('dialogElevation'),
        headerBackgroundColor: tokens.acc,
        headerForegroundColor: onAcc,
        headerHeadlineStyle: textTheme.headlineSmall?.copyWith(color: onAcc),
        weekdayStyle: textTheme.labelMedium?.copyWith(color: tokens.ink2),
        dayStyle: textTheme.bodyMedium,
        dayForegroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? onAcc : tokens.ink),
        dayBackgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? tokens.acc : Colors.transparent),
        dayShape: WidgetStatePropertyAll(shape('radiusButton')),
        todayForegroundColor: WidgetStatePropertyAll(tokens.acc),
        todayBackgroundColor: const WidgetStatePropertyAll(Colors.transparent),
        todayBorder: BorderSide(color: tokens.acc),
        yearForegroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? onAcc : tokens.ink),
        yearBackgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? tokens.acc : Colors.transparent),
        yearShape: WidgetStatePropertyAll(shape('radiusButton')),
        rangePickerBackgroundColor: tokens.surf,
        rangePickerHeaderBackgroundColor: tokens.acc,
        rangePickerHeaderForegroundColor: onAcc,
        rangeSelectionBackgroundColor: tokens.accT,
        rangePickerShape: shape('radiusDialog'),
        dividerColor: tokens.line,
        cancelButtonStyle: ButtonStyle(foregroundColor: WidgetStatePropertyAll(tokens.ink2)),
        confirmButtonStyle: ButtonStyle(foregroundColor: WidgetStatePropertyAll(tokens.accD)),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: tokens.surf,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.horizontal(right: Radius.circular(ui.d('radiusDrawer')))),
        endShape: RoundedRectangleBorder(borderRadius: BorderRadius.horizontal(left: Radius.circular(ui.d('radiusDrawer')))),
        elevation: ui.d('dialogElevation'),
        scrimColor: ui.isCarbon ? const Color(0x80161616) : null,
      ),
      chipTheme: ChipThemeData(
        shape: shape('radiusChip', side: BorderSide(color: tokens.line)),
        backgroundColor: ui.isCarbon ? tokens.surf2 : tokens.surf,
        selectedColor: tokens.accT,
        labelStyle: textTheme.labelMedium?.copyWith(color: tokens.ink),
        side: ui.isCarbon ? BorderSide.none : BorderSide(color: tokens.line),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fieldFill,
        hoverColor: hover ? carbon.layer.fieldHover02 : Colors.transparent,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: inputVPad),
        border: idle(tokens.line2),
        enabledBorder: idle(tokens.line2),
        disabledBorder: idle(tokens.line),
        focusedBorder: focus(ui.isCarbon ? carbon.layer.focus : tokens.acc),
        errorBorder: focus(tokens.bad),
        focusedErrorBorder: focus(tokens.bad),
        labelStyle: textTheme.labelMedium,
        floatingLabelStyle: textTheme.labelMedium?.copyWith(color: tokens.ink2),
        helperStyle: textTheme.bodySmall,
        hintStyle: textTheme.bodyMedium?.copyWith(color: tokens.ink3),
        isDense: ui.inputHeight < 36,
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(tokens.surf),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(shape('radiusMenu')),
          elevation: WidgetStatePropertyAll(ui.d('menuElevation')),
        ),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(tokens.surf),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(shape('radiusMenu')),
          elevation: WidgetStatePropertyAll(ui.d('menuElevation')),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(style: primaryButton),
      elevatedButtonTheme: ElevatedButtonThemeData(style: primaryButton),
      // Carbon tertiary: accent outline that fills on hover.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          shape: buttonShape,
          side: WidgetStateProperty.resolveWith((s) => BorderSide(
                color: s.contains(WidgetState.disabled) ? carbon.button.buttonDisabled : (ui.isCarbon ? tokens.acc : tokens.line2),
                width: ui.borderWidth.clamp(1, 3),
              )),
          backgroundColor: WidgetStateProperty.resolveWith((s) {
            if (!ui.isCarbon) return Colors.transparent;
            if (s.contains(WidgetState.pressed)) return accActive;
            if (s.contains(WidgetState.hovered) && hover) return tokens.acc;
            return Colors.transparent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((s) {
            if (s.contains(WidgetState.disabled)) return carbon.text.textDisabled;
            if (!ui.isCarbon) return tokens.ink;
            if ((s.contains(WidgetState.hovered) && hover) || s.contains(WidgetState.pressed)) return onAcc;
            return tokens.accD;
          }),
          overlayColor: WidgetStatePropertyAll(ui.isCarbon ? Colors.transparent : tokens.surf2),
          padding: buttonPadding,
          minimumSize: buttonSize,
          textStyle: buttonText,
          iconSize: iconSize,
        ),
      ),
      // Carbon ghost.
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          shape: buttonShape,
          foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? carbon.text.textDisabled : tokens.accD),
          overlayColor: WidgetStatePropertyAll(hoverFill),
          padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: (ui.d('buttonPaddingH') * 0.75).clamp(6, 40))),
          minimumSize: WidgetStatePropertyAll(Size(32, (ui.buttonHeight * 0.8).clamp(24, 64))),
          textStyle: buttonText,
          iconSize: iconSize,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          shape: buttonShape,
          overlayColor: WidgetStatePropertyAll(hoverFill),
          iconSize: iconSize,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: buttonShape,
          backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? (ui.isCarbon ? tokens.ink : tokens.accT) : Colors.transparent),
          foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? (ui.isCarbon ? tokens.paper : tokens.ink) : tokens.ink2),
          side: WidgetStatePropertyAll(BorderSide(color: ui.isCarbon ? tokens.ink : tokens.line2)),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: tokens.acc,
        foregroundColor: onAcc,
        elevation: ui.d('menuElevation'),
        shape: shape('radiusButton'),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: tokens.surf,
        surfaceTintColor: Colors.transparent,
        elevation: ui.d('menuElevation'),
        shape: shape('radiusMenu', side: ui.isCarbon ? BorderSide.none : BorderSide(color: tokens.line)),
        textStyle: textTheme.bodyMedium,
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(tokens.surf2),
        dataRowColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.selected)) return tokens.sel;
          if (s.contains(WidgetState.hovered) && hover) return hoverFill;
          return tokens.surf;
        }),
        headingRowHeight: ui.d('tableHeaderHeight'),
        dataRowMinHeight: ui.d('tableRowHeight'),
        dataRowMaxHeight: ui.d('tableRowHeight') + 8,
        headingTextStyle: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        dataTextStyle: textTheme.bodyMedium,
        dividerThickness: 1,
        horizontalMargin: 16,
      ),
      listTileTheme: ListTileThemeData(
        selectedColor: tokens.ink,
        selectedTileColor: tokens.sel,
        iconColor: tokens.ink2,
        shape: shape('radiusButton'),
        dense: ui.s('density') == 'compact',
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: tokens.ink,
        unselectedLabelColor: tokens.ink2,
        labelStyle: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        unselectedLabelStyle: textTheme.bodyMedium,
        indicator: UnderlineTabIndicator(borderSide: BorderSide(color: tokens.acc, width: ui.isCarbon ? 2 : 3)),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: tokens.line,
        overlayColor: WidgetStatePropertyAll(hoverFill),
      ),
      switchTheme: SwitchThemeData(
        // Carbon toggle: green when on, gray when off, white handle.
        trackColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.disabled)) return carbon.button.buttonDisabled;
          if (s.contains(WidgetState.selected)) return ui.isCarbon ? carbon.layer.supportSuccess : tokens.acc;
          return ui.isCarbon ? carbon.layer.toggleOff : tokens.line2;
        }),
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        thumbIcon: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) && ui.isCarbon ? Icon(Icons.check, size: 12, color: carbon.layer.supportSuccess) : null,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        // Carbon checkboxes fill with the primary text colour, not the accent.
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? (ui.isCarbon ? tokens.ink : tokens.acc) : Colors.transparent),
        checkColor: WidgetStatePropertyAll(ui.isCarbon ? tokens.surf : Colors.white),
        side: BorderSide(color: tokens.ink, width: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ui.d('radiusInput').clamp(0, 4) + (ui.isCarbon ? 2 : 0))),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? tokens.ink : tokens.ink2),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: tokens.acc,
        inactiveTrackColor: tokens.line,
        thumbColor: tokens.acc,
        overlayShape: SliderComponentShape.noOverlay,
        trackHeight: 2,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
        showValueIndicator: ShowValueIndicator.onDrag,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: tokens.acc,
        linearTrackColor: tokens.line,
        circularTrackColor: Colors.transparent,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll(6),
        radius: Radius.circular(ui.d('radiusInput').clamp(0, 3)),
        thumbColor: WidgetStatePropertyAll(tokens.line2.withValues(alpha: 0.7)),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: tokens.ink, borderRadius: ui.radius('radiusTooltip')),
        textStyle: textTheme.bodySmall?.copyWith(color: tokens.paper),
        waitDuration: const Duration(milliseconds: 400),
      ),
      badgeTheme: BadgeThemeData(backgroundColor: ui.isCarbon ? carbon.layer.supportError : tokens.bad, textColor: Colors.white),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: tokens.surf,
        selectedIconTheme: IconThemeData(color: tokens.ink),
        unselectedIconTheme: IconThemeData(color: tokens.ink2),
        indicatorColor: tokens.sel,
        indicatorShape: shape('radiusButton'),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: tokens.surf,
        selectedItemColor: tokens.accD,
        unselectedItemColor: tokens.ink2,
        type: BottomNavigationBarType.fixed,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ui.isCarbon ? CarbonPalette.gray80 : tokens.ink,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: ui.isCarbon ? CarbonPalette.gray10 : tokens.paper),
        actionTextColor: ui.isCarbon ? CarbonPalette.blue40 : tokens.accT,
        shape: shape('radiusTooltip'),
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: DividerThemeData(color: tokens.line, thickness: 1, space: 1),
    );
  }
}

class _NoTransitionsBuilder extends PageTransitionsBuilder {
  const _NoTransitionsBuilder();

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) => child;
}
