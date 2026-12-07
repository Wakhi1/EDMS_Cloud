import 'dart:async';

import 'worker_pool_stub.dart' if (dart.library.io) 'worker_pool_io.dart' as impl;

/// A pool of background isolates that spreads CPU-heavy work (JSON decoding
/// of large responses, CSV/text parsing, offline-cache encoding, ...) across
/// the machine's processor cores, so the UI isolate stays free to render.
///
/// * Size: one worker per core, minus one for the UI isolate (clamped to
///   1..8). Workers start lazily on first use and stay alive.
/// * Load balancing: every task goes to the worker with the fewest tasks in
///   flight (ties broken round-robin), so a long job on one core never
///   queues short jobs behind it while other cores sit idle.
/// * On the web there are no isolates; tasks run inline.
///
/// Tasks are closures sent to another isolate, so they must not capture
/// anything that can't cross an isolate boundary (sockets, UI objects,
/// Riverpod refs). Plain data — strings, maps, lists, numbers — is fine.
abstract class WorkerPool {
  static WorkerPool? _instance;

  /// The app-wide pool.
  static WorkerPool get instance => _instance ??= impl.createPool();

  /// Number of worker isolates (1 on web).
  int get size;

  /// Tasks currently running or queued, per worker (for diagnostics).
  List<int> get load;

  /// Runs [task] on the least-loaded worker and returns its result.
  Future<R> run<R>(FutureOr<R> Function() task);

  /// Runs [task] in the pool when [cost] is at least [threshold], otherwise
  /// inline. Hopping isolates costs ~0.1–1 ms and copies the result, which is
  /// only worth it for genuinely heavy work.
  Future<R> runIfHeavy<R>(FutureOr<R> Function() task, {required int cost, int threshold = 48 * 1024}) {
    if (cost < threshold) return Future.sync(task);
    return run(task);
  }

  /// Stops every worker. The pool restarts lazily if used again.
  Future<void> close();
}
