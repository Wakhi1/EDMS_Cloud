import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/api/api_providers.dart';
import 'core/auth/auth_providers.dart';
import 'core/branding/branding_provider.dart';
import 'core/models/company_branding.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_provider.dart';
import 'core/theme/ui_config_provider.dart';
import 'core/utils/page_meta/page_meta.dart';

class PspfEdmsApp extends ConsumerWidget {
  const PspfEdmsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final ui = ref.watch(uiConfigProvider);
    final branding = ref.watch(companyBrandingProvider).valueOrNull ?? CompanyBranding.fallback;

    // Offline copies are kept per user: point the cache at whoever is
    // signed in (kept as-is while signed out, wiped on explicit logout).
    ref.read(apiClientProvider).offlineCache.setScope(ref.watch(currentUserProvider)?.id);

    // Browser tab title/favicon — MaterialApp.title below only covers
    // Flutter's own Title widget; the actual <title>/<link rel="icon">
    // elements in web/index.html need updating directly once branding
    // loads (no-op on non-web platforms, see page_meta_stub.dart).
    ref.listen(companyBrandingProvider, (_, next) {
      final b = next.valueOrNull;
      if (b == null) return;
      updatePageMeta(title: b.shortLabel, faviconUrl: b.hasFavicon ? brandingFaviconUrl() : null);
    });

    return MaterialApp.router(
      title: branding.shortLabel,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(branding: branding, ui: ui),
      darkTheme: AppTheme.dark(branding: branding, ui: ui),
      themeMode: themeMode,
      themeAnimationDuration: ui.b('animations') ? kThemeAnimationDuration : Duration.zero,
      routerConfig: router,
      // Settings → Appearance → Text size scales every label, including the
      // many hand-sized ones, on top of the OS accessibility setting.
      builder: (context, child) {
        if (ui.fontScale == 1.0) return child!;
        final mq = MediaQuery.of(context);
        final osScale = mq.textScaler.scale(10) / 10;
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(osScale * ui.fontScale)),
          child: child!,
        );
      },
    );
  }
}
