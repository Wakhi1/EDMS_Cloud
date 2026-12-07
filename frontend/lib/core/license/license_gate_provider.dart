import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_exception.dart';
import '../api/api_providers.dart';
import '../models/license_status.dart';

/// The license gate: has the first GET /api/license/status finished, may
/// the app be used, and the full [status] (grace warnings, lock reasons)
/// for the activation screen, the shell banner and Settings → License.
class LicenseGateState {
  const LicenseGateState({required this.checking, required this.active, this.status, this.submitting = false, this.error, this.notice});

  final bool checking;
  final bool active;
  final LicenseStatus? status;
  final bool submitting;
  final String? error;

  /// A one-off success message ("License installed").
  final String? notice;

  LicenseGateState copyWith({bool? checking, bool? active, LicenseStatus? status, bool? submitting, String? error, String? notice}) {
    return LicenseGateState(
      checking: checking ?? this.checking,
      active: active ?? this.active,
      status: status ?? this.status,
      submitting: submitting ?? this.submitting,
      error: error,
      notice: notice,
    );
  }
}

/// Hand-written [Notifier] — deliberately not an [AsyncNotifier]: a failed
/// status check must not replace the gate with an error page; it falls
/// back to not blocking the app (the server enforces the license anyway).
///
/// The status is re-read every few minutes, so a license that lapses or is
/// revoked mid-session sends everyone to the activation screen, and a grace
/// warning appears without a reload. These reads are local on the server
/// (it never calls Docsecure on a status request).
class LicenseGateController extends Notifier<LicenseGateState> {
  static const _refreshEvery = Duration(minutes: 5);
  Timer? _timer;

  @override
  LicenseGateState build() {
    _timer = Timer.periodic(_refreshEvery, (_) => _checkStatus());
    ref.onDispose(() => _timer?.cancel());
    _checkStatus();
    return const LicenseGateState(checking: true, active: false);
  }

  Future<void> _checkStatus() async {
    try {
      final status = await ref.read(licenseApiProvider).status();
      state = LicenseGateState(checking: false, active: status.active, status: status);
    } on ApiException {
      // The backend being unreachable (cold start, offline client) is not
      // "not licensed" — a real license failure is a normal response.
      if (state.checking) state = const LicenseGateState(checking: false, active: true);
    }
  }

  /// Re-reads the server's status (no Docsecure call).
  Future<void> recheck() => _checkStatus();

  Future<void> _run(Future<LicenseStatus> Function() call, String okMessage, {String? failMessage}) async {
    state = state.copyWith(submitting: true, error: null, notice: null);
    try {
      final status = await call();
      state = LicenseGateState(
        checking: false,
        active: status.active,
        status: status,
        error: status.active ? null : (failMessage ?? status.message),
        notice: status.active ? okMessage : null,
      );
    } on ApiException catch (e) {
      state = state.copyWith(submitting: false, error: e.message);
    }
  }

  Future<void> activate(String licenseKey) =>
      _run(() => ref.read(licenseApiProvider).activate(licenseKey), 'License activated.', failMessage: 'Activation did not result in a usable license.');

  /// Installs a license file's text.
  Future<void> installFile(String content) => _run(() => ref.read(licenseApiProvider).install(content), 'License installed.');

  /// Checks in with Docsecure now (reconnect after offline / rollback / revocation).
  Future<void> checkNow() => _run(() => ref.read(licenseApiProvider).checkNow(), 'License confirmed with Docsecure.');
}

final licenseGateControllerProvider = NotifierProvider<LicenseGateController, LicenseGateState>(LicenseGateController.new);
