import 'dart:convert';

import 'package:dio/dio.dart';

import 'worker_pool.dart';

/// Dio transformer that decodes large JSON bodies on the [WorkerPool]
/// (spread across CPU cores) instead of the UI isolate. Small bodies are
/// decoded inline — hopping isolates would cost more than it saves.
class PooledJsonTransformer extends SyncTransformer {
  PooledJsonTransformer({int threshold = 32 * 1024})
      : super(jsonDecodeCallback: (text) => WorkerPool.instance.runIfHeavy(() => jsonDecode(text), cost: text.length, threshold: threshold));
}
