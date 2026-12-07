import 'dart:async';

import 'worker_pool.dart';

WorkerPool createPool() => _InlinePool();

class _InlinePool extends WorkerPool {
  @override
  int get size => 1;

  @override
  List<int> get load => const [0];

  @override
  Future<R> run<R>(FutureOr<R> Function() task) => Future.sync(task);

  @override
  Future<void> close() async {}
}
