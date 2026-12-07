import 'dart:convert';

import '../perf/worker_pool.dart';
import 'offline_store_stub.dart' if (dart.library.io) 'offline_store_io.dart' as store;

/// A cached GET response.
class CachedResponse {
  const CachedResponse(this.data, this.savedAt, [this.etag]);
  final Object? data;
  final DateTime savedAt;

  /// The server's per-user revalidation tag (X-EDMS-ETag), when it sent one.
  final String? etag;
}

/// Last-known-good copies of GET responses, per signed-in user, so screens
/// can still show data when the server can't be reached.
///
/// * Memory: a small LRU of recent responses (instant).
/// * Disk (desktop/mobile): one JSON file per request under the app-support
///   folder, written and read on the [WorkerPool] so big payloads never
///   block the UI. Survives restarts, so the app opens offline too.
/// * Scope: entries live under the user id. A different user signing in on
///   the same machine gets their own (empty) scope; explicit logout wipes
///   the scope.
class OfflineCache {
  OfflineCache({this.memoryEntries = 150});

  final int memoryEntries;
  final _memory = <String, CachedResponse>{}; // insertion-ordered (LRU)
  String? _scope;
  String? _root;
  Future<void>? _ready;

  /// Resolves once the last signed-in user's scope has been restored, so a
  /// cold start offline can still serve that user's `/me` and lists.
  Future<void> get ready => _ready ??= _restoreScope();

  Future<void> _restoreScope() async {
    try {
      _root = await store.resolveRoot();
      final root = _root;
      if (root != null) _scope ??= await store.readLastScope(root);
    } catch (_) {/* no saved scope */}
  }

  String? get scope => _scope;

  /// Called whenever the signed-in user changes (null when signed out —
  /// the previous scope is kept on disk until [clearScope]).
  void setScope(Object? userId) {
    if (userId == null) return;
    final next = 'u$userId';
    if (next == _scope) return;
    _scope = next;
    _memory.clear();
    final root = _root;
    if (root != null) store.writeLastScope(root, next).catchError((_) {});
  }

  static String keyFor(String path, Map<String, dynamic>? query) {
    if (query == null || query.isEmpty) return path;
    final keys = query.keys.toList()..sort();
    return '$path?${keys.map((k) => '$k=${query[k]}').join('&')}';
  }

  /// The in-memory copy only (no disk read) — used for revalidation.
  CachedResponse? peek(String key) => _scope == null ? null : _memory[key];

  Future<void> put(String key, Object? data, {String? etag}) async {
    final scope = _scope;
    if (scope == null) return;
    final entry = CachedResponse(data, DateTime.now(), etag);
    _memory.remove(key);
    _memory[key] = entry;
    while (_memory.length > memoryEntries) {
      _memory.remove(_memory.keys.first);
    }
    final root = _root;
    if (root == null) return;
    final file = _fileName(key);
    final savedAt = entry.savedAt.millisecondsSinceEpoch;
    try {
      // Encode + write on a worker core.
      await WorkerPool.instance.run(() async {
        final text = jsonEncode({'t': savedAt, 'k': key, 'e': etag, 'd': data});
        await store.writeEntry(root, scope, file, text);
      });
    } catch (_) {/* caching is best-effort */}
  }

  Future<CachedResponse?> get(String key) async {
    final hit = _memory[key];
    if (hit != null) return hit;
    final scope = _scope;
    final root = _root;
    if (scope == null || root == null) return null;
    final file = _fileName(key);
    try {
      final decoded = await WorkerPool.instance.run(() async {
        final text = await store.readEntry(root, scope, file);
        if (text == null) return null;
        final map = jsonDecode(text) as Map<String, dynamic>;
        if (map['k'] != key) return null; // hash collision
        return [map['t'], map['d'], map['e']];
      });
      if (decoded == null) return null;
      final entry = CachedResponse(decoded[1], DateTime.fromMillisecondsSinceEpoch(decoded[0] as int), decoded[2] as String?);
      _memory[key] = entry;
      return entry;
    } catch (_) {
      return null;
    }
  }

  /// Wipes everything cached for the current user (on logout).
  Future<void> clearScope() async {
    _memory.clear();
    final scope = _scope;
    _scope = null;
    final root = _root;
    if (scope == null || root == null) return;
    try {
      await store.deleteScope(root, scope);
      await store.writeLastScope(root, null);
    } catch (_) {}
  }

  /// Two 32-bit FNV-1a hashes (different offset bases) of the key → a
  /// 64-bit file name. Written with shifts so it compiles for the web too.
  static String _fileName(String key) {
    var a = 0x811c9dc5;
    var b = 0x050c5d1f;
    for (final unit in utf8.encode(key)) {
      a = _fnvStep(a ^ unit);
      b = _fnvStep(b ^ unit);
    }
    return '${a.toRadixString(16).padLeft(8, '0')}${b.toRadixString(16).padLeft(8, '0')}.json';
  }

  /// h * 16777619 (the FNV prime) mod 2^32.
  static int _fnvStep(int h) => (h + (h << 1) + (h << 4) + (h << 7) + (h << 8) + (h << 24)) & 0xFFFFFFFF;

}
