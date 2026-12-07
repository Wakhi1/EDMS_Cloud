import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/perf/worker_pool.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final desktop = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux);
  if (desktop) {
    // Desktops have memory to spare: keep far more decoded thumbnails,
    // logos and page previews so scrolling back never re-decodes them.
    PaintingBinding.instance.imageCache
      ..maximumSize = 2000
      ..maximumSizeBytes = 384 << 20;
  }

  runApp(const ProviderScope(child: PspfEdmsApp()));

  // Start the background worker isolates (one per spare CPU core) once the
  // first frame is up, so the first big list doesn't pay the spawn cost.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final pool = WorkerPool.instance;
    for (var i = 0; i < pool.size; i++) {
      pool.run(() => 0).ignore();
    }
  });
}
