import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'api_client.dart';
import 'api_exception.dart';

/// An upload that stopped part-way. [uploadId] lets the next attempt resume
/// from the chunks the server already has instead of starting over.
class UploadInterrupted implements Exception {
  UploadInterrupted(this.uploadId, this.cause);

  final String? uploadId;
  final ApiException cause;

  String get message => cause.message;

  @override
  String toString() => message;
}

/// Sends a file to POST/PUT /api/uploads in chunks (backend/routes/uploads.routes.js)
/// and returns the completed upload's id, which registration endpoints take
/// instead of a multipart file.
///
/// Built for slow and flaky networks:
///  * each chunk is retried on its own (up to 6 times, backing off from 1 s
///    to 30 s) when the connection drops or the server is busy, so one
///    blip never restarts the whole file;
///  * an interrupted upload resumes ([resumeId]) from the chunks the server
///    already holds;
///  * the chunk size follows the measured speed of earlier chunks (aiming
///    at ~4 s per chunk, 256 KB–8 MB), and two chunks are in flight at once
///    on a good connection, one on a slow one.
class ChunkedUploader {
  ChunkedUploader(this._client);

  final ApiClient _client;

  static const _minChunk = 256 * 1024;
  static const _maxChunk = 8 * 1024 * 1024;
  static const _targetSecondsPerChunk = 4;

  /// Bytes per second seen on recent uploads (shared across uploads in this app session).
  static double? _throughput;

  static int _chunkSizeFor(int fileSize) {
    final measured = _throughput;
    var size = measured == null ? 1024 * 1024 : (measured * _targetSecondsPerChunk).round();
    size = size.clamp(_minChunk, _maxChunk);
    // Round to 64 KB and never above the file itself.
    size = (size ~/ 65536) * 65536;
    return min(max(size, _minChunk), max(fileSize, 1));
  }

  static void _learn(int bytes, Duration took) {
    if (took.inMilliseconds < 50) return;
    final bps = bytes / (took.inMilliseconds / 1000);
    _throughput = _throughput == null ? bps : _throughput! * 0.7 + bps * 0.3;
  }

  static const _backoff = [1, 2, 4, 8, 16, 30];

  static bool _retryable(ApiException e) {
    final code = e.statusCode;
    return e.isNetworkError || code == null || code == 408 || code == 429 || code == 502 || code == 503 || code == 504 || code == 500;
  }

  /// Uploads [bytes]; [onProgress] gets (bytes the server has confirmed + bytes in flight, total).
  Future<String> upload(
    List<int> bytes, {
    required String fileName,
    required String mimeType,
    String? resumeId,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final data = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
    final total = data.length;
    String? id = resumeId;
    try {
      late int chunkSize;
      late int totalChunks;
      var received = <int>{};

      if (id != null) {
        try {
          final r = await _client.get('/api/uploads/$id', offline: false);
          final s = _client.unwrap(r, (d) => d as Map<String, dynamic>);
          if ((s['size'] as num).toInt() != total) throw ApiException(message: 'size changed');
          if (s['status'] != 'open') return id; // already complete
          chunkSize = (s['chunkSize'] as num).toInt();
          totalChunks = (s['totalChunks'] as num).toInt();
          received = ((s['received'] as List?) ?? const []).map((e) => (e as num).toInt()).toSet();
        } on ApiException {
          id = null; // expired or unknown: start a new one
        }
      }
      if (id == null) {
        final r = await _retrying(() => _client.post('/api/uploads', data: {
              'fileName': fileName,
              'mimeType': mimeType,
              'size': total,
              'chunkSize': _chunkSizeFor(total),
            }, cancelToken: cancelToken), cancelToken);
        final s = _client.unwrap(r, (d) => d as Map<String, dynamic>);
        id = s['id'] as String;
        chunkSize = (s['chunkSize'] as num).toInt();
        totalChunks = (s['totalChunks'] as num).toInt();
      }
      final uploadId = id;

      int sizeOf(int i) => i == totalChunks - 1 ? total - chunkSize * (totalChunks - 1) : chunkSize;
      var confirmed = received.fold<int>(0, (s, i) => s + sizeOf(i));
      final inFlight = <int, int>{};
      void report() => onProgress?.call(confirmed + inFlight.values.fold<int>(0, (s, v) => s + v), total);
      report();

      final pending = [for (var i = 0; i < totalChunks; i++) if (!received.contains(i)) i];
      Future<void> worker() async {
        while (pending.isNotEmpty) {
          final i = pending.removeAt(0);
          final start = i * chunkSize;
          final part = Uint8List.sublistView(data, start, start + sizeOf(i));
          final watch = Stopwatch()..start();
          await _retrying(() {
            inFlight[i] = 0;
            return _client.put(
              '/api/uploads/$uploadId/chunks/$i',
              data: Stream<List<int>>.value(part),
              options: Options(
                contentType: 'application/octet-stream',
                headers: {Headers.contentLengthHeader: part.length},
                sendTimeout: const Duration(minutes: 3),
                receiveTimeout: const Duration(minutes: 2),
              ),
              cancelToken: cancelToken,
              onSendProgress: (sent, _) {
                inFlight[i] = sent;
                report();
              },
            );
          }, cancelToken);
          _learn(part.length, watch.elapsed);
          inFlight.remove(i);
          confirmed += part.length;
          report();
        }
      }

      // Two lanes on a decent connection (> 256 KB/s), one on a slow one.
      final lanes = (_throughput ?? 0) > 256 * 1024 && pending.length > 1 ? 2 : 1;
      await Future.wait([for (var l = 0; l < lanes; l++) worker()]);

      final done = await _retrying(() => _client.post('/api/uploads/$uploadId/complete', cancelToken: cancelToken), cancelToken);
      _client.unwrap(done, (_) => null);
      return uploadId;
    } on ApiException catch (e) {
      throw UploadInterrupted(id, e);
    }
  }

  Future<Response<dynamic>> _retrying(Future<Response<dynamic>> Function() send, [CancelToken? cancelToken]) async {
    for (var attempt = 0;; attempt++) {
      try {
        return await send();
      } on ApiException catch (e) {
        if (attempt >= _backoff.length || !_retryable(e) || (cancelToken?.isCancelled ?? false)) rethrow;
        await Future<void>.delayed(Duration(seconds: _backoff[attempt]));
      }
    }
  }

  /// Abandons an upload (frees its staged chunks on the server). Never throws.
  Future<void> abort(String uploadId) async {
    try {
      await _client.delete('/api/uploads/$uploadId');
    } on ApiException {
      // Expires on its own.
    }
  }
}
