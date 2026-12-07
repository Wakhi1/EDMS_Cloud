import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_providers.dart';
import '../auth/auth_providers.dart';
import 'ui_config.dart';

/// The signed-in user's [UiConfig], persisted alongside the theme mode via
/// GET/PUT /api/settings/me/preferences. Changes apply instantly; the write
/// is debounced so dragging a slider doesn't issue a request per frame.
class UiConfigController extends Notifier<UiConfig> {
  Timer? _saveTimer;

  @override
  UiConfig build() {
    final user = ref.watch(currentUserProvider);
    ref.onDispose(() => _saveTimer?.cancel());
    if (user != null) _loadPersisted();
    return const UiConfig();
  }

  Future<void> _loadPersisted() async {
    try {
      final prefs = await ref.read(settingsApiProvider).getMyPreferences();
      state = UiConfig.fromJson(prefs.uiConfig);
    } catch (_) {
      // Cosmetic — keep defaults rather than surface an error.
    }
  }

  void set(String key, Object value) {
    state = state.withValue(key, value);
    _scheduleSave();
  }

  void applyPreset(String presetKey) {
    state = state.withPreset(presetKey);
    _scheduleSave();
  }

  void resetSection(UiSection section) {
    var next = state;
    for (final f in kUiFields.where((f) => f.section == section)) {
      next = next.withValue(f.key, f.defaultValue);
    }
    state = next;
    _scheduleSave();
  }

  void resetAll() {
    state = const UiConfig();
    _scheduleSave();
  }

  /// Replaces the whole config, e.g. from an imported JSON blob.
  void replace(Map<String, dynamic> json) {
    state = UiConfig.fromJson(json);
    _scheduleSave();
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 700), () async {
      try {
        await ref.read(settingsApiProvider).updateMyPreferences(uiConfig: state.toJson());
      } catch (_) {
        // Best-effort; the UI already reflects the change locally.
      }
    });
  }
}

final uiConfigProvider = NotifierProvider<UiConfigController, UiConfig>(UiConfigController.new);
