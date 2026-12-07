import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'worker_pool.dart';

WorkerPool createPool() {
  final cores = Platform.numberOfProcessors;
  return _IsolatePool((cores - 1).clamp(1, 8));
}

class _IsolatePool extends WorkerPool {
  _IsolatePool(this.size);

  @override
  final int size;

  late final List<_Worker> _workers = List.generate(size, (i) => _Worker('edms-worker-$i'));
  int _next = 0;

  @override
  List<int> get load => [for (final w in _workers) w.inFlight];

  @override
  Future<R> run<R>(FutureOr<R> Function() task) {
    // Least-loaded worker; start the scan at a rotating offset so equal
    // loads are spread round-robin instead of always hitting worker 0.
    var best = _workers[_next % size];
    for (var i = 1; i < size; i++) {
      final w = _workers[(_next + i) % size];
      if (w.inFlight < best.inFlight) best = w;
    }
    _next = (_next + 1) % size;
    return best.run(task);
  }

  @override
  Future<void> close() async {
    for (final w in _workers) {
      w.close();
    }
  }
}

class _Worker {
  _Worker(this.name);

  final String name;
  int inFlight = 0;

  Future<SendPort>? _port;
  Isolate? _isolate;
  RawReceivePort? _replies;
  int _nextId = 0;
  final _pending = <int, Completer<Object?>>{};

  Future<SendPort> _start() {
    final ready = Completer<SendPort>();
    final replies = RawReceivePort();
    _replies = replies;
    replies.handler = (Object? message) {
      if (message is SendPort) {
        ready.complete(message);
        return;
      }
      if (message is! List || message.length != 3) return;
      final completer = _pending.remove(message[0] as int);
      if (completer == null) return;
      if (message[2] == true) {
        final error = message[1] as List;
        completer.completeError(WorkerTaskError(error[0] as String), StackTrace.fromString(error[1] as String));
      } else {
        completer.complete(message[1]);
      }
    };
    Isolate.spawn(_workerMain, replies.sendPort, debugName: name, errorsAreFatal: false).then((iso) => _isolate = iso).catchError((Object e, StackTrace s) {
      if (!ready.isCompleted) ready.completeError(e, s);
      _reset(e, s);
      return Isolate.current;
    });
    return ready.future;
  }

  Future<R> run<R>(FutureOr<R> Function() task) async {
    inFlight++;
    try {
      final port = await (_port ??= _start());
      final id = _nextId++;
      final completer = Completer<Object?>();
      _pending[id] = completer;
      try {
        port.send([id, task]);
      } on ArgumentError {
        // The closure captured something that can't cross isolates.
        _pending.remove(id);
        return await task();
      }
      return (await completer.future) as R;
    } on IsolateSpawnException {
      return await task();
    } finally {
      inFlight--;
    }
  }

  void _reset(Object error, StackTrace stack) {
    for (final c in _pending.values) {
      c.completeError(error, stack);
    }
    _pending.clear();
    _replies?.close();
    _replies = null;
    _port = null;
  }

  void close() {
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _reset(StateError('Worker pool closed'), StackTrace.current);
  }
}

void _workerMain(SendPort replies) {
  final inbox = RawReceivePort();
  inbox.handler = (Object? message) async {
    final list = message as List;
    final id = list[0] as int;
    final task = list[1] as FutureOr<Object?> Function();
    try {
      replies.send([id, await task(), false]);
    } catch (e, s) {
      replies.send([id, [e.toString(), s.toString()], true]);
    }
  };
  replies.send(inbox.sendPort);
}

/// A task threw on a worker isolate; [message] is the original error.
class WorkerTaskError implements Exception {
  WorkerTaskError(this.message);
  final String message;
  @override
  String toString() => message;
}
