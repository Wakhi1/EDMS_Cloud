import 'dart:convert';

/// GET/PUT /api/settings/me/preferences — hand-rolled, simple fetch/edit
/// shape (same convention as SystemSettingRow).
class UserPreferences {
  const UserPreferences({required this.themeMode, required this.density, this.uiConfig});

  final String themeMode; // 'system' | 'light' | 'dark'
  final String density; // 'comfortable' | 'compact'

  /// Granular appearance settings (see core/theme/ui_config.dart); null
  /// when never saved or the server predates the column.
  final Map<String, dynamic>? uiConfig;

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    return UserPreferences(
      themeMode: json['theme_mode'] as String? ?? 'system',
      density: json['density'] as String? ?? 'comfortable',
      uiConfig: _decodeConfig(json['ui_config']),
    );
  }

  static Map<String, dynamic>? _decodeConfig(Object? raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {}
    }
    return null;
  }
}
