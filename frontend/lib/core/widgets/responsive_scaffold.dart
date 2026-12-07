import 'package:flutter/material.dart';
import 'package:flutter_carbon/flutter_carbon.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../features/notifications/presentation/notifications_panel.dart';
import '../../features/notifications/providers/notifications_providers.dart';
import '../../features/search/presentation/global_search.dart';
import '../auth/auth_providers.dart';
import '../auth/deployment_access_provider.dart';
import '../access/access.dart';
import '../auth/module_access.dart';
import '../branding/branding_provider.dart';
import '../models/company_branding.dart';
import '../navigation/nav_item.dart';
import '../license/license_widgets.dart';
import '../offline/offline_banner.dart';
import '../router/route_paths.dart';
import '../theme/pspf_tokens.dart';
import '../theme/theme_mode_provider.dart';
import '../theme/ui_config.dart';
import '../theme/ui_config_provider.dart';

const _kDesktopBreakpoint = 1024.0;
const _kTabletBreakpoint = 600.0;

/// The app shell, laid out like the IBM Carbon UI Shell: a 48px header
/// (product name, global search, header actions), a left side nav that is
/// either expanded or an icon rail, and a right-hand notifications panel.
/// Every dimension and colour choice comes from Settings → Appearance
/// ([UiConfig]). Desktop gets the permanent side nav, tablet an icon rail
/// plus hamburger drawer, mobile a bottom bar plus hamburger drawer. Wraps
/// every authenticated route via the ShellRoute in core/router/app_router.dart.
class ResponsiveScaffold extends ConsumerWidget {
  const ResponsiveScaffold({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= _kDesktopBreakpoint;
    final isTablet = width >= _kTabletBreakpoint && width < _kDesktopBreakpoint;
    final isMobile = width < _kTabletBreakpoint;
    final currentPath = GoRouterState.of(context).matchedLocation;
    final ui = context.ui;
    final colors = _NavColors.of(context);
    final rail = isTablet || (isDesktop && ui.s('sideNavMode') == 'rail');

    return GlobalSearchShortcut(
      wide: isDesktop,
      child: Scaffold(
        appBar: _TopAppBar(
          height: ui.d('headerHeight'),
          showHamburger: !isDesktop,
          showSideNavToggle: isDesktop,
          showSearch: isDesktop && ui.b('headerShowSearch'),
          currentPath: currentPath,
        ),
        drawer: isDesktop
            ? null
            : Drawer(
                width: ui.d('sideNavWidth'),
                backgroundColor: colors.background,
                child: _NavDrawerContent(currentPath: currentPath, rail: false),
              ),
        endDrawer: const NotificationsPanel(),
        body: Row(
          children: [
            if (isDesktop || isTablet)
              AnimatedContainer(
                duration: ui.b('animations') ? const Duration(milliseconds: 110) : Duration.zero,
                curve: Curves.easeOut,
                width: rail ? _railWidth(ui) : ui.d('sideNavWidth'),
                decoration: BoxDecoration(
                  color: colors.background,
                  border: Border(right: BorderSide(color: colors.border)),
                ),
                child: _NavDrawerContent(currentPath: currentPath, rail: rail, showCollapseToggle: isDesktop),
              ),
            Expanded(child: Column(children: [const OfflineBanner(), LicenseWarningBanner(onOpenSettings: () => context.go('${RoutePaths.settings}?section=license')), Expanded(child: child)])),
          ],
        ),
        bottomNavigationBar: isMobile ? _BottomNav(currentPath: currentPath) : null,
      ),
    );
  }
}

double _railWidth(UiConfig ui) => (ui.d('navIconSize') + 32).clamp(48, 64);

/// Every literal path a nav item (sidebar/rail/bottom-bar) links to — the
/// screens a user always reaches directly from navigation, never by
/// drilling into something else. Any OTHER matched route (viewer/:id,
/// versions/:id, permissions/:type/:id, ...) is a "detail" screen reached
/// by drilling in, and gets a back button in the app bar since it has no
/// other way out besides the browser's own back button (these routes are
/// entered via context.go(), which replaces rather than pushes, so
/// go_router's own canPop() is never true here regardless of how the user
/// arrived).
final _kTopLevelPaths = kNavGroups.expand((g) => g.items).map((i) => i.path).toSet();

/// Screens that manage deployment-wide state (backend: requireHomeCompany).
const _kDeploymentPaths = {'/integrations', '/backup'};

String? _backTargetFor(String matchedLocation) {
  if (_kTopLevelPaths.contains(matchedLocation)) return null;
  // The document viewer has its own breadcrumb back to the Repository; a
  // back arrow in the app bar there replaced the menu and read as an error.
  if (matchedLocation.startsWith('/viewer/')) return null;
  if (matchedLocation.startsWith('/versions')) return RoutePaths.repository;
  if (matchedLocation.startsWith('/permissions/')) return RoutePaths.permissions;
  return null;
}

/// Side nav palette: Carbon offers a light (layer-01) and a dark (Gray 100)
/// side nav independent of the page theme.
class _NavColors {
  const _NavColors({
    required this.background,
    required this.border,
    required this.text,
    required this.textSelected,
    required this.muted,
    required this.hover,
    required this.selected,
    required this.bar,
  });

  final Color background;
  final Color border;
  final Color text;
  final Color textSelected;
  final Color muted;
  final Color hover;
  final Color selected;
  final Color bar;

  static _NavColors of(BuildContext context) {
    final tokens = context.tokens;
    final ui = context.ui;
    if (ui.s('sideNavStyle') == 'dark') {
      return _NavColors(
        background: CarbonPalette.gray100,
        border: CarbonPalette.gray80,
        text: CarbonPalette.gray30,
        textSelected: CarbonPalette.gray10,
        muted: CarbonPalette.gray50,
        hover: ui.b('hoverEffects') ? CarbonPalette.gray100Hover : Colors.transparent,
        selected: CarbonPalette.gray80,
        bar: tokens.acc,
      );
    }
    return _NavColors(
      background: tokens.surf,
      border: tokens.line,
      text: tokens.ink2,
      textSelected: tokens.ink,
      muted: tokens.ink3,
      hover: Theme.of(context).hoverColor,
      selected: tokens.sel,
      bar: tokens.acc,
    );
  }
}

/// A square Carbon header action (48×48 by default), with a hover fill.
class _HeaderAction extends StatelessWidget {
  const _HeaderAction({required this.icon, required this.tooltip, required this.onTap});

  final Widget icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final size = context.ui.d('headerHeight');
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        hoverColor: context.ui.b('hoverEffects') ? tokens.barInk.withValues(alpha: 0.10) : Colors.transparent,
        child: SizedBox(
          width: size,
          height: size,
          child: IconTheme.merge(data: IconThemeData(color: tokens.barInk, size: 20), child: Center(child: icon)),
        ),
      ),
    );
  }
}

class _TopAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const _TopAppBar({required this.height, required this.showHamburger, required this.showSideNavToggle, required this.showSearch, required this.currentPath});

  final double height;
  final bool showHamburger;
  final bool showSideNavToggle;
  final bool showSearch;
  final String currentPath;

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final carbonIcons = ui.carbonIcons;
    final user = ref.watch(currentUserProvider);
    final themeMode = ref.watch(themeModeProvider);
    final unreadCount = ref.watch(notificationsListProvider).valueOrNull?.where((n) => !n.isRead).length ?? 0;
    final backTarget = _backTargetFor(currentPath);
    final branding = ref.watch(companyBrandingProvider).valueOrNull ?? CompanyBranding.fallback;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final tokens = context.tokens;
    final initials = (user?.fullName ?? '').split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2).map((p) => p[0].toUpperCase()).join();

    Widget leading() {
      if (backTarget != null) {
        return _HeaderAction(
          icon: Icon(carbonIcons ? CarbonIcons.arrowLeft : Icons.arrow_back),
          tooltip: 'Back',
          onTap: () => context.go(backTarget),
        );
      }
      if (showHamburger) {
        return Builder(
          builder: (context) => _HeaderAction(
            icon: Icon(carbonIcons ? CarbonIcons.menu : Icons.menu),
            tooltip: 'Menu',
            onTap: () => Scaffold.of(context).openDrawer(),
          ),
        );
      }
      if (showSideNavToggle) {
        final expanded = ui.s('sideNavMode') == 'expanded';
        return _HeaderAction(
          icon: Icon(carbonIcons ? (expanded ? CarbonIcons.close : CarbonIcons.menu) : (expanded ? Icons.menu_open : Icons.menu)),
          tooltip: expanded ? 'Collapse navigation' : 'Expand navigation',
          onTap: () => ref.read(uiConfigProvider.notifier).set('sideNavMode', expanded ? 'rail' : 'expanded'),
        );
      }
      return const SizedBox(width: 4);
    }

    return AppBar(
      toolbarHeight: height,
      titleSpacing: 0,
      leadingWidth: height,
      leading: leading(),
      automaticallyImplyLeading: false,
      // Product name left, search centred in the remaining space, actions right.
      title: Row(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: branding.shortLabel, style: const TextStyle(fontWeight: FontWeight.w600)),
                  if (ui.isCarbon) const TextSpan(text: '  EDMS', style: TextStyle(fontWeight: FontWeight.w400)),
                ],
              ),
              style: TextStyle(fontSize: 14, letterSpacing: 0.1, color: tokens.barInk),
            ),
          ),
          // A stateful field (its text survives app-bar rebuilds, e.g. when
          // a notification arrives) with live suggestions; see global_search.dart.
          if (showSearch)
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: const GlobalSearchField(),
                ),
              ),
            )
          else
            const Spacer(),
        ],
      ),
      actions: [
        if (!showSearch)
          _HeaderAction(
            icon: Icon(carbonIcons ? CarbonIcons.search : PhosphorIconsRegular.magnifyingGlass),
            tooltip: 'Search',
            onTap: () => GlobalSearchDialog.show(context),
          ),
        Builder(
          builder: (context) => _HeaderAction(
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              smallSize: 8,
              label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
              child: Icon(carbonIcons ? CarbonIcons.notification : PhosphorIconsRegular.bell),
            ),
            tooltip: 'Notifications',
            onTap: () => Scaffold.of(context).openEndDrawer(),
          ),
        ),
        if (ui.b('headerShowThemeToggle'))
          _HeaderAction(
            icon: Icon(
              carbonIcons
                  ? (isDark ? CarbonIcons.light : CarbonIcons.asleep)
                  : (isDark ? PhosphorIconsRegular.sun : PhosphorIconsRegular.moon),
            ),
            tooltip: 'Toggle light/dark',
            onTap: () => ref.read(themeModeProvider.notifier).setMode(isDark || themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark),
          ),
        if (user != null)
          PopupMenuButton<String>(
            tooltip: '${user.fullName} · ${user.role}',
            offset: Offset(0, height),
            onSelected: (v) {
              if (v == 'logout') ref.read(authControllerProvider.notifier).logout();
              if (v == 'appearance') context.go('/settings?section=appearance');
            },
            itemBuilder: (_) => [
              PopupMenuItem<String>(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.fullName, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: tokens.ink)),
                    Text(user.role, style: TextStyle(fontSize: 12, color: tokens.ink2)),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem<String>(value: 'appearance', child: Text('Customise appearance')),
              const PopupMenuItem<String>(value: 'logout', child: Text('Sign out')),
            ],
            child: SizedBox(
              height: height,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: tokens.acc, borderRadius: BorderRadius.circular(ui.isCarbon ? 14 : 0)),
                      child: Text(
                        initials.isEmpty ? '?' : initials,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                    ),
                    if (MediaQuery.sizeOf(context).width >= 1200) ...[
                      const SizedBox(width: 8),
                      Text(user.role, style: TextStyle(fontSize: 12, color: tokens.barInk.withValues(alpha: 0.8))),
                    ],
                    const SizedBox(width: 4),
                    Icon(carbonIcons ? CarbonIcons.chevronDown : PhosphorIconsRegular.caretDown, size: 14, color: tokens.barInk.withValues(alpha: 0.7)),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(width: 4),
      ],
    );
  }
}

class _NavDrawerContent extends ConsumerWidget {
  const _NavDrawerContent({required this.currentPath, required this.rail, this.showCollapseToggle = false});

  final String currentPath;
  final bool rail;
  final bool showCollapseToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = _NavColors.of(context);
    final ui = context.ui;
    final user = ref.watch(currentUserProvider);
    final carbonIcons = ui.carbonIcons;

    Widget footerButton({required IconData icon, required String label, required VoidCallback onTap}) {
      final tile = InkWell(
        onTap: onTap,
        hoverColor: colors.hover,
        child: Container(
          width: double.infinity,
          height: ui.d('navItemHeight') + 8,
          padding: EdgeInsets.symmetric(horizontal: rail ? 0 : 16),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: colors.border))),
          child: Row(
            mainAxisAlignment: rail ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              Icon(icon, size: ui.d('navIconSize'), color: colors.text),
              if (!rail) ...[
                const SizedBox(width: 12),
                Text(label, style: TextStyle(fontSize: 14, color: colors.text)),
              ],
            ],
          ),
        ),
      );
      return rail ? Tooltip(message: label, preferBelow: false, child: tile) : tile;
    }

    return Material(
      color: Colors.transparent,
      child: Column(
        children: [
          if (ui.b('navShowUserCard') && !rail)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: colors.border))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user?.fullName ?? '—',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.textSelected),
                  ),
                  Text(
                    user?.role ?? '—',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: colors.muted),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              children: [
                for (var i = 0; i < kNavGroups.length; i++)
                  _NavGroupSection(group: kNavGroups[i], currentPath: currentPath, rail: rail, colors: colors, first: i == 0),
              ],
            ),
          ),
          if (showCollapseToggle)
            footerButton(
              icon: carbonIcons
                  ? (rail ? CarbonIcons.sidePanelOpen : CarbonIcons.sidePanelClose)
                  : (rail ? Icons.keyboard_double_arrow_right : Icons.keyboard_double_arrow_left),
              label: rail ? 'Expand' : 'Collapse',
              onTap: () => ref.read(uiConfigProvider.notifier).set('sideNavMode', rail ? 'expanded' : 'rail'),
            ),
          footerButton(
            icon: carbonIcons ? CarbonIcons.logout : PhosphorIconsRegular.signOut,
            label: 'Sign out',
            onTap: () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
    );
  }
}

class _NavGroupSection extends ConsumerWidget {
  const _NavGroupSection({required this.group, required this.currentPath, required this.rail, required this.colors, required this.first});

  final NavGroup group;
  final String currentPath;
  final bool rail;
  final _NavColors colors;
  final bool first;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(currentUserProvider)?.role;
    final unreadCount = ref.watch(notificationsListProvider).valueOrNull?.where((n) => !n.isRead).length ?? 0;
    final access = ref.watch(deploymentAccessProvider).valueOrNull;
    // Unknown until loaded — don't flash a lock on the home company's admins.
    final isHomeCompany = access?.homeCompany ?? true;
    final showTitles = context.ui.b('navShowGroupTitles');
    // Modules the company switched off (Settings → Feature flags) and ones
    // the role cannot open at all disappear from the menu.
    final perms = ref.watch(accessProvider);
    final items = [for (final item in group.items) if (item.moduleKey == null || perms.can(item.moduleKey!)) item];
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (rail || !showTitles)
          if (!first) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Divider(color: colors.border, indent: rail ? 12 : 16, endIndent: rail ? 12 : 16))
          else const SizedBox.shrink()
        else
          Padding(
            padding: EdgeInsets.fromLTRB(16, first ? 4 : 16, 16, 6),
            child: Text(
              group.title,
              style: TextStyle(fontSize: 12, letterSpacing: 0.32, fontWeight: FontWeight.w600, color: colors.muted),
            ),
          ),
        for (final item in items)
          _NavTile(
            item: item,
            rail: rail,
            colors: colors,
            selected: currentPath == item.path,
            maybeLocked: (item.moduleKey != null && role != null && !(kModuleAllowedRoles[item.moduleKey]?.contains(role) ?? true)) ||
                // Deployment-wide screens: only the organisation that runs the deployment.
                (_kDeploymentPaths.contains(item.path) && !isHomeCompany),
            trailingCount: item.path == RoutePaths.notifications ? unreadCount : 0,
          ),
      ],
    );
  }
}

class _NavTile extends ConsumerWidget {
  const _NavTile({
    required this.item,
    required this.rail,
    required this.colors,
    required this.selected,
    required this.maybeLocked,
    this.trailingCount = 0,
  });

  final NavItem item;
  final bool rail;
  final _NavColors colors;
  final bool selected;
  final bool maybeLocked;
  final int trailingCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final ui = context.ui;
    final iconSize = ui.d('navIconSize');
    final barWidth = ui.d('navSelectionBar');
    final icon = Icon(ui.carbonIcons ? item.carbonIcon : item.icon, size: iconSize, color: selected ? colors.textSelected : colors.text);

    final tile = InkWell(
      onTap: () {
        // Every nav click starts the target page fresh — see
        // resetPerUserUiState's doc comment (core/auth/auth_providers.dart).
        resetPerUserUiStateFromWidget(ref);
        context.go(item.path);
      },
      hoverColor: colors.hover,
      child: Container(
        height: ui.d('navItemHeight'),
        padding: EdgeInsets.only(left: rail ? 0 : 16 - barWidth, right: rail ? 0 : 12),
        decoration: BoxDecoration(
          color: selected ? colors.selected : Colors.transparent,
          border: barWidth > 0 ? Border(left: BorderSide(color: selected ? colors.bar : Colors.transparent, width: barWidth)) : null,
        ),
        child: rail
            ? Center(
                child: Badge(
                  isLabelVisible: trailingCount > 0,
                  smallSize: 7,
                  label: null,
                  child: icon,
                ),
              )
            : Row(
                children: [
                  icon,
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        letterSpacing: 0.16,
                        color: selected ? colors.textSelected : colors.text,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (trailingCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(color: tokens.bad, borderRadius: BorderRadius.circular(ui.isCarbon ? 8 : 0)),
                      child: Text(
                        trailingCount > 99 ? '99+' : '$trailingCount',
                        style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                    ),
                  if (maybeLocked) ...[
                    const SizedBox(width: 4),
                    Icon(ui.carbonIcons ? CarbonIcons.locked : Icons.lock_outline, size: 13, color: colors.muted),
                  ],
                ],
              ),
      ),
    );
    return rail ? Tooltip(message: item.label, waitDuration: const Duration(milliseconds: 250), child: tile) : tile;
  }
}

class _BottomNav extends ConsumerWidget {
  const _BottomNav({required this.currentPath});

  final String currentPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final carbonIcons = context.ui.carbonIcons;
    final perms = ref.watch(accessProvider);
    final flatItems = kNavGroups.expand((g) => g.items).toList(growable: false);
    final primary = [
      for (final p in kBottomNavPaths)
        for (final i in flatItems.where((i) => i.path == p).take(1))
          if (i.moduleKey == null || perms.can(i.moduleKey!)) i,
    ];
    final selectedIndex = kBottomNavPaths.indexOf(currentPath);

    return BottomNavigationBar(
      currentIndex: selectedIndex < 0 ? 0 : selectedIndex,
      type: BottomNavigationBarType.fixed,
      onTap: (i) {
        if (i == primary.length) {
          Scaffold.of(context).openDrawer();
          return;
        }
        resetPerUserUiStateFromWidget(ref);
        context.go(primary[i].path);
      },
      items: [
        for (final item in primary)
          BottomNavigationBarItem(icon: Icon(carbonIcons ? item.carbonIcon : item.icon, size: 20), label: item.shortLabel ?? item.label),
        BottomNavigationBarItem(icon: Icon(carbonIcons ? CarbonIcons.overflowMenuHorizontal : Icons.more_horiz), label: 'More'),
      ],
    );
  }
}
