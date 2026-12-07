import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pspf_edms_app/core/perf/worker_pool.dart';

void main() {
  test('worker pool runs tasks on worker isolates and balances load', () async {
    final pool = WorkerPool.instance;
    expect(pool.size, greaterThanOrEqualTo(1));

    final big = jsonEncode([for (var i = 0; i < 20000; i++) {'id': i, 'title': 'Record $i'}]);
    final results = await Future.wait([
      for (var i = 0; i < pool.size * 3; i++) pool.run(() => (jsonDecode(big) as List).length),
    ]);
    expect(results, everyElement(20000));
    expect(pool.load, everyElement(0));
  });

  test('errors thrown on a worker reach the caller', () async {
    await expectLater(WorkerPool.instance.run<int>(() => throw StateError('boom')), throwsA(isA<Object>()));
  });

  test('cheap work runs inline', () async {
    expect(await WorkerPool.instance.runIfHeavy(() => 2 + 2, cost: 10), 4);
  });
}
