import 'dart:async';

import 'package:flutter/foundation.dart';

/// Whether the API server is currently reachable, as observed from real
/// traffic: any response (even a 4xx) means online; a connection-level
/// failure means offline. While offline, [probe] is retried every few
/// seconds (backing off to 30 s) so the app recovers on its own.
class ConnectivityStatus extends ChangeNotifier {
  ConnectivityStatus({required this.probe});

  /// Lightweight reachability check (the API's /health endpoint).
  final Future<void> Function() probe;

  bool _online = true;
  bool get online => _online;

  /// When the most recent cached (stale) response was served, if any since
  /// going offline.
  DateTime? _servingCacheFrom;
  DateTime? get servingCacheFrom => _servingCacheFrom;

  Timer? _timer;
  int _attempt = 0;
  bool _checking = false;
  bool get checking => _checking;

  void markOnline() {
    if (_online) return;
    _online = true;
    _servingCacheFrom = null;
    _attempt = 0;
    _timer?.cancel();
    notifyListeners();
  }

  void markOffline() {
    if (!_online) return;
    _online = false;
    notifyListeners();
    _schedule();
  }

  void noteCacheServed(DateTime savedAt) {
    if (_servingCacheFrom == null || savedAt.isBefore(_servingCacheFrom!)) {
      _servingCacheFrom = savedAt;
      notifyListeners();
    }
  }

  void _schedule() {
    _timer?.cancel();
    final seconds = [3, 5, 10, 20, 30][_attempt.clamp(0, 4)];
    _timer = Timer(Duration(seconds: seconds), retryNow);
  }

  /// Checks reachability immediately (also used by the banner's Retry).
  Future<void> retryNow() async {
    if (_online || _checking) return;
    _checking = true;
    notifyListeners();
    try {
      await probe();
      _checking = false;
      markOnline();
    } catch (_) {
      _checking = false;
      _attempt++;
      notifyListeners();
      _schedule();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
