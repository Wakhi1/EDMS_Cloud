import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'ui_config.dart';

/// Text scale. Carbon mode follows the IBM productive type set (body-01
/// 14px, label-01 12px, heading-03 20px, light display numerals); classic
/// keeps the original dense PSPF mockup sizes. The font family comes from
/// [UiConfig.fontFamily]; global text size is applied as a TextScaler in
/// app.dart so hard-coded sizes scale too.
class AppTypography {
  const AppTypography._();

  static TextTheme textTheme(Color ink, Color ink2, UiConfig ui) {
    TextTheme base;
    try {
      base = GoogleFonts.getTextTheme(ui.fontFamily);
    } catch (_) {
      base = GoogleFonts.ibmPlexSansTextTheme();
    }
    final heading = ui.headingWeight;
    final title = ui.d('pageTitleSize');

    if (!ui.isCarbon) {
      return base
          .copyWith(
            displaySmall: base.displaySmall?.copyWith(fontSize: 34, fontWeight: FontWeight.w700, color: ink, height: 1.1),
            headlineSmall: base.headlineSmall?.copyWith(fontSize: 26, fontWeight: heading, color: ink),
            titleLarge: base.titleLarge?.copyWith(fontSize: 20, fontWeight: heading, color: ink),
            titleMedium: base.titleMedium?.copyWith(fontSize: title * 0.85, fontWeight: heading, color: ink),
            titleSmall: base.titleSmall?.copyWith(fontSize: 14.5, fontWeight: FontWeight.w600, color: ink),
            bodyLarge: base.bodyLarge?.copyWith(fontSize: 15, color: ink),
            bodyMedium: base.bodyMedium?.copyWith(fontSize: 13, color: ink),
            bodySmall: base.bodySmall?.copyWith(fontSize: 11.5, color: ink2),
            labelLarge: base.labelLarge?.copyWith(fontSize: 12.5, fontWeight: ui.buttonWeight, letterSpacing: 0.06, color: ink),
            labelMedium: base.labelMedium?.copyWith(fontSize: 11, letterSpacing: 0.1, color: ink2),
            labelSmall: base.labelSmall?.copyWith(fontSize: 10.5, letterSpacing: 0.08, color: ink2),
          )
          .apply(bodyColor: ink, displayColor: ink);
    }

    return base
        .copyWith(
          displaySmall: base.displaySmall?.copyWith(fontSize: 32, fontWeight: FontWeight.w300, color: ink, height: 1.2),
          headlineSmall: base.headlineSmall?.copyWith(fontSize: 28, fontWeight: FontWeight.w400, color: ink, height: 1.29),
          titleLarge: base.titleLarge?.copyWith(fontSize: 20, fontWeight: FontWeight.w400, color: ink, height: 1.4),
          titleMedium: base.titleMedium?.copyWith(fontSize: title, fontWeight: heading, color: ink, height: 1.4),
          titleSmall: base.titleSmall?.copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: ink, letterSpacing: 0.16),
          bodyLarge: base.bodyLarge?.copyWith(fontSize: 16, color: ink, height: 1.5),
          bodyMedium: base.bodyMedium?.copyWith(fontSize: 14, color: ink, letterSpacing: 0.16, height: 1.43),
          bodySmall: base.bodySmall?.copyWith(fontSize: 12, color: ink2, letterSpacing: 0.32, height: 1.33),
          labelLarge: base.labelLarge?.copyWith(fontSize: 14, fontWeight: ui.buttonWeight, letterSpacing: 0.16, color: ink),
          labelMedium: base.labelMedium?.copyWith(fontSize: 12, letterSpacing: 0.32, color: ink2),
          labelSmall: base.labelSmall?.copyWith(fontSize: 11, letterSpacing: 0.32, color: ink2),
        )
        .apply(bodyColor: ink, displayColor: ink);
  }
}
