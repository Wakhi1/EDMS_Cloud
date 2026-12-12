import 'dart:async';

import 'package:dio/dio.dart';

import '../env/env.dart';
import 'api_exception.dart';
import 'dio_trust_anchor.dart';
import 'endpoints.dart';
import '../offline/connectivity.dart';
import '../offline/offline_cache.dart';
import '../perf/json_transformer.dart';

/// Thin wrapper around a configured [Dio] instance. Resource classes call
/// [get]/[post]/[put]/[delete] (not `dio.get` etc directly) so that every
/// failure — network error, non-2xx response, whatever — surfaces to
/// callers as a plain [ApiException], never a [DioException]. (Dio always
/// throws its own [DioException] at the await point of a failed request;
/// stuffing an ApiException into `DioException.error` does NOT change what
/// gets thrown, so callers must unwrap it — that unwrapping happens once,
/// here, instead of in every catch clause across the app.)
///
/// Auth-related interceptors (JWT attach, 401 refresh-and-retry) are added
/// separately by core/auth/auth_providers.dart once the token store
/// exists, to avoid a circular dependency between the API layer and the
/// auth layer. They run inside Dio's own interceptor chain, so a request
/// that succeeds after a token refresh never reaches [_guard] as a
/// failure at all.
class ApiClient {
  ApiClient({OfflineCache? offlineCache}) : dio = _buildDio(), offlineCache = offlineCache ?? OfflineCache() {
    connectivity = ConnectivityStatus(probe: () => dio.get<dynamic>(Endpoints.health));
  }

  final Dio dio;

  /// Last-known-good GET responses, served when the server is unreachable.
  final OfflineCache offlineCache;

  /// Online/offline state, derived from real traffic.
  late final ConnectivityStatus connectivity;

  /// Set by core/api/api_providers.dart. Fired whenever a request fails
  /// with 403, so the router can navigate to /access-denied without this
  /// class needing to know about go_router.
  void Function(ApiException)? onForbidden;

  static Dio _buildDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: Env.apiBaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        contentType: 'application/json',
      ),
    );
    // Large JSON bodies are decoded on a worker core, not the UI isolate.
    dio.transformer = PooledJsonTransformer();
    applyTrustAnchors(dio);
    return dio;
  }

  /// [silent403]: when true, a 403 on this call does NOT trigger the
  /// global onForbidden navigation — for calls used by widgets that
  /// already degrade gracefully in place (e.g. Dashboard's per-section
  /// previews, each independently gated and each rendering its own
  /// "not available for your role" message). Screens whose entire purpose
  /// IS the gated module (Repository, a future Reports screen, ...) should
  /// leave this false so a 403 sends the user to /access-denied.
  ///
  /// GETs are idempotent, so a connection-level failure (a stale keep-alive
  /// socket dropped by a proxy, a blip on the network) is retried twice
  /// with a short backoff before giving up. If it still fails, the last
  /// cached copy of the same request is returned instead (when one exists)
  /// and [connectivity] flips to offline. [offline] = false opts a call out
  /// of the cache (binary downloads, one-shot checks).
  Future<Response<dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    bool silent403 = false,
    bool offline = true,
    ProgressCallback? onReceiveProgress,
  }) async {
    final cacheable = offline && onReceiveProgress == null && (options?.responseType == null || options?.responseType == ResponseType.json);
    if (!cacheable) {
      return _guard(
        () => _withRetry(() => dio.get<dynamic>(path, queryParameters: queryParameters, options: options, onReceiveProgress: onReceiveProgress)),
        silent403: silent403,
      );
    }
    final key = OfflineCache.keyFor(path, queryParameters);
    // Identical GETs already in flight (several widgets watching the same
    // list at once) share one request.
    final pending = _inFlight[key];
    if (pending != null) return pending;
    final future = _cachedGet(key, path, queryParameters, options, silent403);
    _inFlight[key] = future;
    try {
      return await future;
    } finally {
      _inFlight.remove(key);
    }
  }

  final _inFlight = <String, Future<Response<dynamic>>>{};

  /// GET with revalidation: when a copy is in memory with the server's tag,
  /// the request carries X-EDMS-If-None-Match and an unchanged answer comes
  /// back as an empty 304 — the copy is reused without downloading or
  /// parsing the body again. Tags are per user on the server and this cache
  /// is scoped per user, so nothing crosses accounts.
  Future<Response<dynamic>> _cachedGet(String key, String path, Map<String, dynamic>? queryParameters, Options? options, bool silent403) async {
    await offlineCache.ready;
    final known = offlineCache.peek(key);
    final etag = known?.etag;
    final requestOptions = etag == null
        ? options
        : (options ?? Options()).copyWith(
            headers: {...?options?.headers, 'X-EDMS-If-None-Match': etag},
            validateStatus: (s) => s != null && ((s >= 200 && s < 300) || s == 304),
          );
    try {
      final response = await _guard(
        () => _withRetry(() => dio.get<dynamic>(path, queryParameters: queryParameters, options: requestOptions)),
        silent403: silent403,
      );
      if (etag != null && response.statusCode == 304) {
        return Response<dynamic>(
          requestOptions: response.requestOptions,
          data: known!.data,
          statusCode: 200,
          headers: response.headers,
          extra: {'revalidated': true},
        );
      }
      final data = response.data;
      if (response.statusCode == 200 && (data is Map || data is List)) {
        unawaited(offlineCache.put(key, data, etag: response.headers.value('x-edms-etag')));
      }
      return response;
    } on ApiException catch (e) {
      if (!e.isNetworkError) rethrow;
      final cached = await offlineCache.get(key);
      if (cached == null) rethrow;
      connectivity.noteCacheServed(cached.savedAt);
      return Response<dynamic>(
        requestOptions: RequestOptions(path: path, queryParameters: queryParameters),
        data: cached.data,
        statusCode: 200,
        extra: {'fromOfflineCache': true, 'cachedAt': cached.savedAt},
      );
    }
  }

  static const _retryDelays = [Duration(milliseconds: 300), Duration(milliseconds: 900)];

  Future<Response<dynamic>> _withRetry(Future<Response<dynamic>> Function() request) async {
    for (var attempt = 0;; attempt++) {
      try {
        return await request();
      } on DioException catch (e) {
        if (attempt >= _retryDelays.length || !_isTransient(e)) rethrow;
        await Future<void>.delayed(_retryDelays[attempt]);
      }
    }
  }

  static bool _isTransient(DioException e) =>
      e.type == DioExceptionType.connectionError ||
      e.type == DioExceptionType.connectionTimeout ||
      (e.type == DioExceptionType.unknown && e.response == null);

  Future<Response<dynamic>> post(String path, {dynamic data, Options? options, bool silent403 = false, ProgressCallback? onSendProgress, CancelToken? cancelToken}) {
    return _guard(() => dio.post<dynamic>(path, data: data, options: options, onSendProgress: onSendProgress, cancelToken: cancelToken), silent403: silent403);
  }

  Future<Response<dynamic>> put(String path, {dynamic data, Options? options, bool silent403 = false, ProgressCallback? onSendProgress, CancelToken? cancelToken}) {
    return _guard(() => dio.put<dynamic>(path, data: data, options: options, onSendProgress: onSendProgress, cancelToken: cancelToken), silent403: silent403);
  }

  Future<Response<dynamic>> delete(String path, {dynamic data, Options? options, bool silent403 = false}) {
    return _guard(() => dio.delete<dynamic>(path, data: data, options: options), silent403: silent403);
  }

  Future<Response<dynamic>> _guard(Future<Response<dynamic>> Function() request, {required bool silent403}) async {
    try {
      final response = await request();
      connectivity.markOnline();
      return response;
    } on DioException catch (e) {
      if (e.response != null) {
        connectivity.markOnline();
      } else if (_isTransient(e)) {
        connectivity.markOffline();
      }
      final apiException = ApiException.fromDioException(e);
      if (apiException.isForbidden && !silent403) onForbidden?.call(apiException);
      throw apiException;
    }
  }

  /// Unwraps the backend's `{success, message, data}` envelope. Throws
  /// [ApiException] if `success` is false (shouldn't normally happen here —
  /// a non-2xx response is already converted to [ApiException] by [_guard]
  /// before this is reached — but some endpoints return `success:false`
  /// with a 200 status in edge cases).
  T unwrap<T>(Response<dynamic> response, T Function(dynamic data) parse) {
    final body = response.data;
    if (body is Map<String, dynamic> && body.containsKey('success')) {
      if (body['success'] == true) {
        return parse(body['data']);
      }
      throw ApiException(
        message: (body['message'] as String?) ?? 'Request failed',
        statusCode: response.statusCode,
        rawErrors: body['errors'],
      );
    }
    return parse(body);
  }

  /// Unwraps a list response into a typed list.
  List<T> unwrapList<T>(Response<dynamic> response, T Function(Map<String, dynamic> json) fromJson) {
    return unwrap(response, (data) {
      if (data is! List) return <T>[];
      return data.whereType<Map<String, dynamic>>().map(fromJson).toList(growable: false);
    });
  }
}
