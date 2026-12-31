import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_kuy/models/catalog_state.dart';

const productId = '123e4567-e89b-12d3-a456-426614174000';

final initialTime = DateTime.utc(2026, 12, 31, 4);

Map<String, dynamic> response({
  DateTime? at,
  int quantity = 10,
  int price = 15000,
  bool empty = false,
}) {
  return {
    'snapshotAt': (at ?? initialTime).toIso8601String(),
    'businessDate': '2026-12-31',
    'availabilityScope': 'ELIGIBLE_PUSHCARTS',
    'items': empty
        ? []
        : [
            {
              'id': productId,
              'sku': 'KOPI-01',
              'name': 'Kopi Susu',
              'category': 'Kopi',
              'price': price,
              'baseUnit': 'cup',
              'isActive': true,
              'availableQuantity': quantity,
              'isAvailable': quantity > 0,
            },
          ],
  };
}

void main() {
  group('CAT-V1 shared catalog state', () {
    test('initial state is idle and blocks checkout', () {
      final state = CatalogState(
        loader: () async => response(),
        clock: () => initialTime,
      );
      addTearDown(state.dispose);

      expect(state.status, CatalogStatus.idle);
      expect(state.canCheckout, isFalse);
      expect(state.snapshot, isNull);
    });

    test('loading blocks checkout until snapshot arrives', () async {
      final pending = Completer<Object?>();
      final state = CatalogState(
        loader: () => pending.future,
        clock: () => initialTime,
      );
      addTearDown(state.dispose);

      final future = state.refresh();

      expect(state.status, CatalogStatus.loading);
      expect(state.canCheckout, isFalse);

      pending.complete(response());

      expect(await future, isTrue);
      expect(state.status, CatalogStatus.ready);
      expect(state.canCheckout, isTrue);
    });

    test('refresh replaces snapshot and price', () async {
      var price = 15000;

      final state = CatalogState(
        loader: () async => response(price: price),
        clock: () => initialTime,
      );
      addTearDown(state.dispose);

      await state.refresh();

      price = 18000;

      final future = state.refresh();

      expect(state.status, CatalogStatus.refreshing);
      expect(state.canCheckout, isFalse);

      await future;

      expect(state.snapshot!.items.single.price, 18000);
      expect(state.snapshot!.items.single.id, productId);
      expect(state.canCheckout, isTrue);
    });

    test('empty snapshot replaces previous products', () async {
      var empty = false;

      final state = CatalogState(
        loader: () async => response(empty: empty),
        clock: () => initialTime,
      );
      addTearDown(state.dispose);

      await state.refresh();
      empty = true;

      expect(await state.refresh(), isFalse);
      expect(state.status, CatalogStatus.empty);
      expect(state.snapshot!.items, isEmpty);
      expect(state.canCheckout, isFalse);
    });

    test('sold-out catalog remains visible but blocked', () async {
      final state = CatalogState(
        loader: () async => response(quantity: 0),
        clock: () => initialTime,
      );
      addTearDown(state.dispose);

      await state.refresh();

      expect(state.status, CatalogStatus.ready);
      expect(state.snapshot!.items, hasLength(1));
      expect(state.canCheckout, isFalse);
    });

    test('network failure retains display but blocks checkout', () async {
      var fail = false;

      final state = CatalogState(
        loader: () async {
          if (fail) {
            throw StateError('network failed');
          }

          return response();
        },
        clock: () => initialTime,
      );
      addTearDown(state.dispose);

      await state.refresh();
      fail = true;

      expect(await state.refresh(), isFalse);
      expect(state.status, CatalogStatus.error);
      expect(state.snapshot, isNotNull);
      expect(state.canCheckout, isFalse);
    });

    test('malformed response fails closed', () async {
      final state = CatalogState(
        loader: () async => {'items': []},
        clock: () => initialTime,
      );
      addTearDown(state.dispose);

      expect(await state.refresh(), isFalse);
      expect(state.status, CatalogStatus.error);
      expect(state.snapshot, isNull);
      expect(state.canCheckout, isFalse);
    });

    test('successful retry recovers from error', () async {
      var fail = true;

      final state = CatalogState(
        loader: () async {
          if (fail) {
            throw StateError('failed');
          }

          return response();
        },
        clock: () => initialTime,
      );
      addTearDown(state.dispose);

      await state.refresh();
      fail = false;

      expect(await state.refresh(), isTrue);
      expect(state.canCheckout, isTrue);
    });

    test('older request cannot overwrite newer response', () async {
      final first = Completer<Object?>();
      final second = Completer<Object?>();
      var calls = 0;

      final state = CatalogState(
        loader: () => calls++ == 0 ? first.future : second.future,
        clock: () => initialTime,
      );
      addTearDown(state.dispose);

      final oldRequest = state.refresh();
      final newRequest = state.refresh();

      second.complete(response(price: 18000));
      expect(await newRequest, isTrue);

      first.complete(response(price: 15000));
      expect(await oldRequest, isFalse);

      expect(state.snapshot!.items.single.price, 18000);
      expect(state.canCheckout, isTrue);
    });

    test('older failure cannot invalidate newer response', () async {
      final first = Completer<Object?>();
      final second = Completer<Object?>();
      var calls = 0;

      final state = CatalogState(
        loader: () => calls++ == 0 ? first.future : second.future,
        clock: () => initialTime,
      );
      addTearDown(state.dispose);

      final oldRequest = state.refresh();
      final newRequest = state.refresh();

      second.complete(response());
      await newRequest;

      first.completeError(StateError('old failure'));
      await oldRequest;

      expect(state.status, CatalogStatus.ready);
      expect(state.canCheckout, isTrue);
    });

    test('latest failure cannot be bypassed by old success', () async {
      final first = Completer<Object?>();
      final second = Completer<Object?>();
      var calls = 0;

      final state = CatalogState(
        loader: () => calls++ == 0 ? first.future : second.future,
        clock: () => initialTime,
      );
      addTearDown(state.dispose);

      final oldRequest = state.refresh();
      final newRequest = state.refresh();

      second.completeError(StateError('latest failure'));
      await newRequest;

      first.complete(response());
      await oldRequest;

      expect(state.status, CatalogStatus.error);
      expect(state.canCheckout, isFalse);
    });

    test('session invalidation discards pending response', () async {
      final pending = Completer<Object?>();

      final state = CatalogState(
        loader: () => pending.future,
        clock: () => initialTime,
      );
      addTearDown(state.dispose);

      final future = state.refresh();

      state.invalidateSession();

      pending.complete(response());

      expect(await future, isFalse);
      expect(state.status, CatalogStatus.idle);
      expect(state.snapshot, isNull);
    });

    test('session invalidation clears existing snapshot', () async {
      final state = CatalogState(
        loader: () async => response(),
        clock: () => initialTime,
      );
      addTearDown(state.dispose);

      await state.refresh();
      state.invalidateSession();

      expect(state.snapshot, isNull);
      expect(state.canCheckout, isFalse);
    });

    test('expired snapshot blocks checkout', () async {
      var now = initialTime;

      final state = CatalogState(
        loader: () async => response(),
        clock: () => now,
      );
      addTearDown(state.dispose);

      await state.refresh();

      now = now.add(const Duration(seconds: 60));

      expect(state.status, CatalogStatus.stale);
      expect(state.canCheckout, isFalse);
    });

    test('already stale response is rejected', () async {
      final state = CatalogState(
        loader: () async => response(),
        clock: () => initialTime.add(
          const Duration(seconds: 61),
        ),
      );
      addTearDown(state.dispose);

      expect(await state.refresh(), isFalse);
      expect(state.status, CatalogStatus.stale);
      expect(state.canCheckout, isFalse);
    });

    test('future snapshot beyond skew is rejected', () async {
      final state = CatalogState(
        loader: () async => response(
          at: initialTime.add(const Duration(seconds: 6)),
        ),
        clock: () => initialTime,
      );
      addTearDown(state.dispose);

      expect(await state.refresh(), isFalse);
      expect(state.canCheckout, isFalse);
    });

    test('new request with older server timestamp is rejected', () async {
      var at = initialTime;

      final state = CatalogState(
        loader: () async => response(at: at),
        clock: () => initialTime,
      );
      addTearDown(state.dispose);

      await state.refresh();

      at = initialTime.subtract(const Duration(seconds: 1));

      expect(await state.refresh(), isFalse);
      expect(state.status, CatalogStatus.error);
      expect(state.canCheckout, isFalse);
    });

    test('checkout forces a new catalog request', () async {
      var calls = 0;

      final state = CatalogState(
        loader: () async {
          calls++;
          return response();
        },
        clock: () => initialTime,
      );
      addTearDown(state.dispose);

      await state.refresh();

      expect(await state.refreshForCheckout(), isTrue);
      expect(calls, 2);
    });

    test('checkout refresh blocks newly sold-out catalog', () async {
      var quantity = 10;

      final state = CatalogState(
        loader: () async => response(quantity: quantity),
        clock: () => initialTime,
      );
      addTearDown(state.dispose);

      await state.refresh();

      quantity = 0;

      expect(await state.refreshForCheckout(), isFalse);
      expect(state.canCheckout, isFalse);
    });

    test('disposed state ignores pending responses', () async {
      final pending = Completer<Object?>();

      final state = CatalogState(
        loader: () => pending.future,
        clock: () => initialTime,
      );

      final future = state.refresh();
      state.dispose();

      pending.complete(response());

      expect(await future, isFalse);
    });

    testWidgets('expiry timer notifies listeners', (tester) async {
      var now = initialTime;
      var notifications = 0;

      final state = CatalogState(
        loader: () async => response(),
        clock: () => now,
        maxAge: const Duration(seconds: 2),
      );
      addTearDown(state.dispose);

      state.addListener(() => notifications++);

      await state.refresh();

      final before = notifications;

      now = now.add(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 2));

      expect(state.status, CatalogStatus.stale);
      expect(state.canCheckout, isFalse);
      expect(notifications, greaterThan(before));
    });
  });
}
