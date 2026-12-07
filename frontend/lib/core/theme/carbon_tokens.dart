import 'package:flutter/material.dart';
import 'package:flutter_carbon/flutter_carbon.dart';

import 'pspf_tokens.dart';
import 'ui_config.dart';

/// Maps an IBM Carbon theme (White / Gray 10 / Gray 90 / Gray 100 from
/// flutter_carbon) onto the app's [PspfTokens], so every screen — which all
/// read colours through `context.tokens` — picks up the Carbon palette
/// without per-screen changes.
class CarbonTokens {
  const CarbonTokens._();

  static CarbonThemeData carbonFor(Brightness brightness, UiConfig ui) {
    if (brightness == Brightness.dark) {
      return ui.s('carbonDark') == 'g90' ? G90Theme.theme : G100Theme.theme;
    }
    return ui.s('carbonLight') == 'white' ? WhiteTheme.theme : G10Theme.theme;
  }

  static PspfTokens tokensFor(CarbonThemeData c, Brightness brightness, UiConfig ui) {
    final dark = brightness == Brightness.dark;
    final l = c.layer;
    final t = c.text;
    final acc = c.button.buttonPrimary;

    final headerStyle = ui.s('headerStyle');
    final bar = switch (headerStyle) {
      'light' => l.layer01,
      'brand' => acc,
      _ => CarbonPalette.gray100,
    };
    final barInk = switch (headerStyle) {
      'light' => t.textPrimary,
      'brand' => CarbonPalette.white,
      _ => CarbonPalette.gray10,
    };
    final barLine = ui.b('headerAccentLine')
        ? acc
        : switch (headerStyle) {
            'light' => l.borderSubtle01,
            'brand' => acc,
            _ => CarbonPalette.gray80,
          };

    return PspfTokens(
      paper: l.background,
      surf: l.layer01,
      surf2: l.layerAccent01,
      surf3: l.layerAccentHover01,
      ink: t.textPrimary,
      ink2: t.textSecondary,
      ink3: t.textHelper,
      line: l.borderSubtle01,
      line2: l.borderStrong01,
      acc: acc,
      accD: t.linkPrimary,
      accT: l.highlight,
      acc2: dark ? CarbonPalette.purple40 : CarbonPalette.purple60,
      bar: bar,
      barInk: barInk,
      barLine: barLine,
      // Carbon's support-* swatches are tuned for icons/fills; the text-safe
      // variants (green 60 / yellow 70 on light) keep status labels legible.
      ok: dark ? CarbonPalette.green40 : CarbonPalette.green60,
      warn: dark ? CarbonPalette.yellow30 : const Color(0xFF8E6A00),
      bad: dark ? CarbonPalette.red40 : CarbonPalette.red60,
      info: dark ? CarbonPalette.blue40 : CarbonPalette.blue70,
      sel: l.layerSelected01,
    );
  }
}
