import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_providers.dart';
import 'auth_providers.dart';

/// Whether the signed-in user's company runs this deployment, and whether
/// they may manage deployment-wide settings, integrations, backups and the
/// active watermark (backend: rbac.middleware.js#requireHomeCompany).
/// Screens use it to hide what the server would refuse, rather than
/// bouncing the user to Access Denied. Re-fetched when the user changes.
final deploymentAccessProvider = FutureProvider<({bool homeCompany, bool canManage})>((ref) {
  ref.watch(currentUserProvider.select((u) => u?.id));
  return ref.watch(settingsApiProvider).deploymentAccess();
});

/// Synchronous view for widgets: until the answer arrives, assume the
/// stricter case (no deployment management), so nothing flashes up and
/// then disappears.
final canManageDeploymentProvider = Provider<bool>((ref) => ref.watch(deploymentAccessProvider).valueOrNull?.canManage ?? false);
final isHomeCompanyProvider = Provider<bool>((ref) => ref.watch(deploymentAccessProvider).valueOrNull?.homeCompany ?? false);
