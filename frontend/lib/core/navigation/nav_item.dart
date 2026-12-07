import 'package:flutter/widgets.dart';
import 'package:flutter_carbon/flutter_carbon.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../router/route_paths.dart';

class NavItem {
  const NavItem({
    required this.label,
    required this.icon,
    required this.carbonIcon,
    required this.path,
    this.moduleKey,
    this.shortLabel,
  });

  final String label;
  final String? shortLabel;
  final PhosphorIconData icon;

  /// IBM Carbon glyph used when Settings → Appearance → Navigation icons
  /// is "Carbon" (the default).
  final IconData carbonIcon;
  final String path;

  /// Key into [kModuleAllowedRoles] (core/auth/module_access.dart) — null
  /// means not server-gated (e.g. dashboard, sharing placeholder).
  final String? moduleKey;
}

class NavGroup {
  const NavGroup(this.title, this.items);

  final String title;
  final List<NavItem> items;
}

/// Matches the design mockup's grouping (Work / Records / Governance /
/// Security & Access / Administration). Phase 1 implements Dashboard,
/// Repository, Search and the Sharing placeholder; everything else routes
/// to a "Coming in Phase 2" stand-in screen so navigation never dead-ends.
const kNavGroups = <NavGroup>[
  NavGroup('Work', [
    NavItem(label: 'Dashboard', shortLabel: 'Home', icon: PhosphorIconsDuotone.gauge, carbonIcon: CarbonIcons.dashboard, path: RoutePaths.dashboard),
    NavItem(label: 'Approvals', shortLabel: 'Approve', icon: PhosphorIconsDuotone.checkSquareOffset, carbonIcon: CarbonIcons.taskApproved, path: '/approvals', moduleKey: 'approvals'),
    NavItem(label: 'Notifications', shortLabel: 'Alerts', icon: PhosphorIconsDuotone.bell, carbonIcon: CarbonIcons.notification, path: '/notifications'),
  ]),
  NavGroup('Records', [
    NavItem(label: 'Repository', shortLabel: 'Files', icon: PhosphorIconsDuotone.folders, carbonIcon: CarbonIcons.folder, path: RoutePaths.repository, moduleKey: 'repository'),
    NavItem(label: 'Smart Upload', shortLabel: 'Upload', icon: PhosphorIconsDuotone.uploadSimple, carbonIcon: CarbonIcons.documentImport, path: '/upload', moduleKey: 'capture'),
    NavItem(label: 'Capture & Scan', shortLabel: 'Capture', icon: PhosphorIconsDuotone.scan, carbonIcon: CarbonIcons.scan, path: '/capture', moduleKey: 'capture'),
    NavItem(label: 'Search', shortLabel: 'Search', icon: PhosphorIconsDuotone.magnifyingGlass, carbonIcon: CarbonIcons.search, path: RoutePaths.search, moduleKey: 'repository'),
    NavItem(label: 'Clients', shortLabel: 'Clients', icon: PhosphorIconsDuotone.handshake, carbonIcon: CarbonIcons.userProfile, path: '/clients', moduleKey: 'clients'),
    NavItem(label: 'Sharing & Links', shortLabel: 'Share', icon: PhosphorIconsDuotone.shareNetwork, carbonIcon: CarbonIcons.share, path: RoutePaths.sharing, moduleKey: 'sharing'),
  ]),
  NavGroup('Governance', [
    NavItem(label: 'Audit Trail', shortLabel: 'Audit', icon: PhosphorIconsDuotone.listMagnifyingGlass, carbonIcon: CarbonIcons.recentlyViewed, path: '/audit', moduleKey: 'audit'),
    NavItem(label: 'Retention & Disposal', shortLabel: 'Retention', icon: PhosphorIconsDuotone.archive, carbonIcon: CarbonIcons.archive, path: '/retention', moduleKey: 'retention'),
  ]),
  NavGroup('Security & Access', [
    NavItem(label: 'Folder & Document Access', shortLabel: 'Access', icon: PhosphorIconsDuotone.lockKey, carbonIcon: CarbonIcons.locked, path: '/permissions', moduleKey: 'permissions'),
    NavItem(label: 'Authentication & Sessions', shortLabel: 'Security', icon: PhosphorIconsDuotone.shieldCheck, carbonIcon: CarbonIcons.security, path: '/security'),
    // Users, groups and departments are one module: People & Organisation.
    NavItem(label: 'People & Organisation', shortLabel: 'People', icon: PhosphorIconsDuotone.usersThree, carbonIcon: CarbonIcons.userMultiple, path: '/people', moduleKey: 'people'),
  ]),
  NavGroup('Administration', [
    NavItem(label: 'Workflow Designer', shortLabel: 'Workflow', icon: PhosphorIconsDuotone.flowArrow, carbonIcon: CarbonIcons.flow, path: '/workflow', moduleKey: 'workflow'),
    NavItem(label: 'Integrations', shortLabel: 'Links', icon: PhosphorIconsDuotone.plugs, carbonIcon: CarbonIcons.connect, path: '/integrations', moduleKey: 'integrations'),
    NavItem(label: 'Reports', shortLabel: 'Reports', icon: PhosphorIconsDuotone.chartBar, carbonIcon: CarbonIcons.report, path: '/reports', moduleKey: 'reports'),
    // Settings has no moduleKey: every role reaches it for the self-service
    // Profile/Appearance tabs; the System Settings tab itself is gated
    // client-side (see settings_screen.dart's _kSystemSettingsRoles) since
    // the underlying API is admin/Records-Manager only.
    NavItem(label: 'Settings', shortLabel: 'Settings', icon: PhosphorIconsDuotone.gearSix, carbonIcon: CarbonIcons.settings, path: '/settings'),
    // No moduleKey: backup access is hard-gated server-side, not part of
    // the configurable module matrix — see module_access.dart's note.
    NavItem(label: 'Backup & Disaster Recovery', shortLabel: 'Backup', icon: PhosphorIconsDuotone.cloudArrowUp, carbonIcon: CarbonIcons.dataBackup, path: '/backup'),
  ]),
];

const kBottomNavPaths = [RoutePaths.dashboard, RoutePaths.repository, RoutePaths.search, '/approvals'];
