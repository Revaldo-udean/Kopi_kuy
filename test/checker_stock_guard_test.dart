import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_kuy/core/services/api_client.dart';
import 'package:kopi_kuy/screens/checker/checker_stock.dart';

const scope = StockScope('staff1', 'hub2', 'HUB-02', 'loc2');

JsonRow balance(String id, String name, {int qty = 10, int held = 1}) => {
  'id': id,
  'locationId': 'loc2',
  'bucket': 'AVAILABLE',
  'quantityOnHand': qty,
  'quantityHeld': held,
  'batch': {
    'product': {'id': 'p-$name', 'name': name},
  },
};

CheckerStock sample() => CheckerStock.parse(scope, [
  balance('one', 'A'), balance('two', 'B'), balance('three', 'C'),
]);

JsonRow receipt(JsonRow body, {bool replayed = false}) => {
  'data': {
    'operationKey': body['operationKey'],
    'balanceId': body['balanceId'],
    'movementId': 'm-${body["balanceId"]}',
    'replayed': replayed,
  },
};

void main() {
  test('Only a single active assignment is accepted', () {
    final a = {
      'warehouse': {'id': 'hub2', 'code': 'HUB-02',
        'inventoryLocation': {'id': 'loc2'}},
    };
    StockScope parse(List rows) => StockScope.parse('staff1', {
      'data': {'warehouseAssignments': rows},
    });
    expect(parse([a]).scope, scope.scope);
    expect(() => parse([]), throwsStateError);
    expect(() => parse([a, a]), throwsStateError);
    expect(() => parse([{}]), throwsStateError);
  });

  test('No wrong location, duplicate, truncated or impossible balance', () {
    final a = balance('id1', 'A');
    expect(() => CheckerStock.parse(scope, [{...a, 'locationId': 'other'}]),
        throwsStateError);
    expect(() => CheckerStock.parse(scope, [a, a]), throwsStateError);
    expect(() => CheckerStock.parse(scope, List.filled(200, a)), throwsStateError);
    expect(() => CheckerStock.parse(scope, [balance('x', 'A', held: 20)]),
        throwsStateError);
    expect(CheckerStock.parse(scope, []).available('A'), 0);
  });

  test('Sum available across batches but never correct total into one batch', () {
    final s = CheckerStock.parse(scope, [
      balance('a', 'A'), balance('b', 'A', qty: 15, held: 2),
    ]);
    expect(s.available('A'), 22);
    expect(() => StockQueue.create(s, {'A': 20}, true, 'test'), throwsStateError);
    expect(() => StockQueue.create(sample(), {'B': 0}, true, 'test'), throwsStateError);
    expect(() => StockQueue.create(sample(), {'D': 2}, false, 'test'), throwsStateError);
    final q = StockQueue.create(sample(), {'A': 8}, true, 'test');
    expect(q.lines.single['body']['deltaOnHand'], -2);
  });

  test('Assignment, stock version and account changes fail closed', () {
    final s = sample();
    final q = StockQueue.create(s, {'A': 3}, false, 'test');
    final other = CheckerStock(const StockScope('staff2', 'hub2', 'HUB-02', 'loc2'));
    expect(() => StockQueue.restore(q.encode(), other), throwsStateError);
    expect(() => s.checkFresh(other, ['A']), throwsStateError);
    final newer = CheckerStock.parse(scope, [balance('one', 'A', qty: 9)]);
    expect(() => s.checkFresh(newer, ['A']), throwsStateError);
    expect(() => s.checkFresh(sample(), ['A']), returnsNormally);
  });

  test('Drop response after B commits: A skipped, B replayed, C sent once', () async {
    String? disk;
    final applied = <String, int>{};
    final calls = <String>[];
    final bodies = <String, String>{};
    final confirmed = <String>[];
    var lose = true;
    Future<void> save(String? raw) async { disk = raw; }
    Future<JsonRow> post(JsonRow body) async {
      expect(disk, isNotNull);
      final id = body['balanceId'] as String;
      final key = body['operationKey'] as String;
      calls.add(id);
      final replay = bodies.containsKey(key);
      if (replay) {
        expect(jsonEncode(body), bodies[key]);
      } else {
        bodies[key] = jsonEncode(body);
        applied[id] = (applied[id] ?? 0) + (body['deltaOnHand'] as int);
      }
      if (id == 'two' && lose) {
        lose = false;
        throw TimeoutException('reply lost');
      }
      return receipt(body, replayed: replay);
    }
    void ack(String name, int value) { confirmed.add(name); }
    final q = StockQueue.create(sample(), {'A': 2, 'B': 3, 'C': 4}, false, 'test');
    await expectLater(q.send(persist: save, post: post, confirmed: ack),
        throwsA(isA<TimeoutException>()));
    expect(confirmed, ['A']);
    expect(q.lines.map((e) => e['name']).toList(), ['B', 'C']);
    final restored = StockQueue.restore(disk!, sample());
    expect(restored.encode(), disk);
    await restored.send(persist: save, post: post, confirmed: ack);
    expect(calls, ['one', 'two', 'two', 'three']);
    expect(applied, {'one': 2, 'two': 3, 'three': 4});
    expect(confirmed, ['A', 'B', 'C']);
    expect(disk, isNull);
  });

  test('Missing confirmation never advances the queue', () async {
    final q = StockQueue.create(sample(), {'A': 1}, false, 'test');
    String? disk;
    await expectLater(q.send(
      persist: (v) async { disk = v; },
      post: (_) async => {'data': {}},
      confirmed: (_, v) => fail('not confirmed'),
    ), throwsStateError);
    expect(disk, q.encode());
    expect(q.lines, hasLength(1));
  });

  test('Do not submit without a durable journal', () async {
    final q = StockQueue.create(sample(), {'A': 1}, false, 'test');
    var sent = 0;
    await expectLater(q.send(
      persist: (_) async => throw StateError('disk'),
      post: (body) async { sent++; return receipt(body); },
      confirmed: (_, v) => fail('not sent'),
    ), throwsStateError);
    expect(sent, 0);
  });

  test('Second save while sending cannot start another request', () async {
    final q = StockQueue.create(sample(), {'A': 1}, false, 'test');
    final wait = Completer<void>();
    var sent = 0;
    Future<void> run() => q.send(
      persist: (_) async {},
      post: (body) async { sent++; await wait.future; return receipt(body); },
      confirmed: (_, v) {},
    );
    final first = run();
    await expectLater(run(), throwsStateError);
    wait.complete();
    await first;
    expect(sent, 1);
  });

  test('Stale correction requires evidence, not a recalculated delta', () async {
    final q = StockQueue.create(sample(), {'A': 7}, true, 'test');
    final changed = CheckerStock.parse(scope, [balance('one', 'A', qty: 7)]);
    await expectLater(q.checkResume(changed, (_) async => []), throwsStateError);
    q.lines.first['sent'] = true;
    await expectLater(q.checkResume(changed, (_) async => []), throwsStateError);
    await q.checkResume(changed, (_) async => [
      {'operationKey': q.lines.first['body']['operationKey'],
        'actorUserId': scope.user, 'balanceId': 'one', 'deltaOnHand': -3},
    ]);
    expect(q.lines.first['body']['deltaOnHand'], -3);
  });

  test('Fresh rejected item releases form; ambiguous result stays locked', () async {
    for (final prior in [false, true]) {
      final q = StockQueue.create(sample(), {'A': 1}, false, 'test');
      if (prior) q.lines.first['sent'] = true;
      String? disk;
      await expectLater(q.send(
        persist: (v) async { disk = v; },
        post: (_) async => throw const ApiException(403, 'denied'),
        confirmed: (_, v) => fail('rejected'),
      ), prior ? throwsA(isA<ApiException>()) : throwsStateError);
      expect(disk == null, !prior);
    }
  });
}
