import '../../models/system_setting_row.dart';
import '../../models/user_preferences.dart';
import '../api_client.dart';
import '../endpoints.dart';

/// GET /api/settings/scanning — readable by every signed-in user (the Scan
/// dialog needs it), unlike the admin-only full settings list.
typedef ScanningSettings = ({
  String ocrEngine,
  String ocrLanguage,
  String scanBridgeUrl,
  bool serverNaps2Installed,
  bool ocrOnUpload,
  bool ocrManualEnabled,
  int uploadMaxMb,
  bool checklistAutoRename,
});

/// Mirrors backend/routes/settings.routes.js.
class SettingsApi {
  SettingsApi(this._client);

  final ApiClient _client;

  Future<List<SystemSettingRow>> list() async {
    final response = await _client.get(Endpoints.settings);
    return _client.unwrapList(response, SystemSettingRow.fromJson);
  }

  /// PUT /api/settings/:key — System Administrator only server-side, no
  /// client-side pre-check (matches IntegrationsApi.update).
  Future<void> update(String key, String value) async {
    final response = await _client.put(Endpoints.settingByKey(key), data: {'value': value});
    _client.unwrap(response, (_) => null);
  }

  /// GET /api/settings/deployment-access — whether the signed-in user's
  /// company runs this deployment (homeCompany), and whether they may
  /// manage deployment-wide settings, integrations and backups (canManage).
  Future<({bool homeCompany, bool canManage})> deploymentAccess() async {
    final response = await _client.get(Endpoints.settingsDeploymentAccess, silent403: true);
    return _client.unwrap(response, (data) {
      final map = data as Map<String, dynamic>;
      return (homeCompany: map['homeCompany'] == true, canManage: map['canManage'] == true);
    });
  }

  Future<ScanningSettings> getScanning() async {
    final response = await _client.get(Endpoints.settingsScanning);
    return _client.unwrap(response, (data) {
      final map = data as Map<String, dynamic>;
      return (
        ocrEngine: map['ocrEngine'] as String? ?? 'builtin',
        ocrLanguage: map['ocrLanguage'] as String? ?? 'eng',
        scanBridgeUrl: map['scanBridgeUrl'] as String? ?? 'http://127.0.0.1:7820',
        serverNaps2Installed: map['serverNaps2Installed'] == true,
        ocrOnUpload: map['ocrOnUpload'] != false,
        ocrManualEnabled: map['ocrManualEnabled'] != false,
        uploadMaxMb: (map['uploadMaxMb'] as num?)?.toInt() ?? 500,
        checklistAutoRename: map['checklistAutoRename'] == true,
      );
    });
  }

  Future<UserPreferences> getMyPreferences() async {
    final response = await _client.get(Endpoints.settingsMyPreferences);
    return _client.unwrap(response, (data) => UserPreferences.fromJson(data as Map<String, dynamic>));
  }

  Future<void> updateMyPreferences({String? themeMode, String? density, Map<String, Object>? uiConfig}) async {
    final response = await _client.put(
      Endpoints.settingsMyPreferences,
      data: {'themeMode': ?themeMode, 'density': ?density, 'uiConfig': ?uiConfig},
    );
    _client.unwrap(response, (_) => null);
  }

  /// PUT /api/settings/theme — pushes this company's brand colors up to
  /// docsecure-platform-provider (System Administrator only server-side).
  /// Each color is "#RRGGBB" or null to leave it unchanged.
  Future<void> updateTheme({String? primaryColor, String? secondaryColor, String? accentColor}) async {
    final response = await _client.put(
      Endpoints.settingsTheme,
      data: {'primaryColor': ?primaryColor, 'secondaryColor': ?secondaryColor, 'accentColor': ?accentColor},
    );
    _client.unwrap(response, (_) => null);
  }
}
