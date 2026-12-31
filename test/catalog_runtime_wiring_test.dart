import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_kuy/models/catalog_state.dart';
import 'package:kopi_kuy/services/catalog_service.dart';

Map<String, dynamic> catalogAt(
  DateTime timestamp,
  String businessDate,
) {
  return {
    'snapshotAt': timestamp.toIso8601String(),
    'businessDate': businessDate,
    'availabilityScope': 'ELIGIBLE_PUSHCARTS',
    'items': [
      {
        'id': '11111111-1111-4111-8111-111111111111',
        'sku': 'TEST-COFFEE',
        'name': 'Test Coffee',
        'category': 'Coffee',
        'price': 15000,
        'baseUnit': 'cup',
        'isActive': true,
        'availableQuantity': 5,
        'isAvailable': true,
      },
    ],
  };
}

void main() {
  test('application catalog instance is stable', () {
    final first = sharedCatalogState;
    final second = sharedCatalogState;

    expect(identical(first, second), isTrue);
    expect(sharedCatalogState.status, CatalogStatus.idle);
  });

  test('session invalidation clears catalog and checkout', () async {
    final now = DateTime.utc(2026, 12, 31, 4);

    final state = CatalogState(
      clock: () => now,
      loader: () async => catalogAt(now, '2026-12-31'),
    );

    addTearDown(state.dispose);

    expect(await state.refresh(), isTrue);
    expect(state.canCheckout, isTrue);

    state.invalidateSession();

    expect(state.snapshot, isNull);
    expect(state.status, CatalogStatus.idle);
    expect(state.canCheckout, isFalse);
  });

  test('old session response cannot restore catalog', () async {
    final now = DateTime.utc(2026, 12, 31, 4);
    final response = Completer<Object?>();

    final state = CatalogState(
      clock: () => now,
      loader: () => response.future,
    );

    addTearDown(state.dispose);

    final pending = state.refresh();
    state.invalidateSession();

    response.complete(catalogAt(now, '2026-12-31'));

    expect(await pending, isFalse);
    expect(state.snapshot, isNull);
    expect(state.status, CatalogStatus.idle);
    expect(state.canCheckout, isFalse);
  });

  test('WIB date rollover invalidates young snapshot', () async {
    var now = DateTime.utc(2026, 12, 31, 16, 59, 50);
    final capturedAt = now;

    final state = CatalogState(
      clock: () => now,
      loader: () async => catalogAt(
        capturedAt,
        '2026-12-31',
      ),
    );

    addTearDown(state.dispose);

    expect(await state.refresh(), isTrue);
    expect(state.canCheckout, isTrue);

    now = now.add(const Duration(seconds: 11));

    expect(state.isFresh, isFalse);
    expect(state.status, CatalogStatus.stale);
    expect(state.canCheckout, isFalse);
  });

  test('previous WIB business date response is rejected', () async {
    final now = DateTime.utc(2027, 1, 1, 17, 0, 5);
    final capturedAt = now.subtract(
      const Duration(seconds: 10),
    );

    final state = CatalogState(
      clock: () => now,
      loader: () async => catalogAt(
        capturedAt,
        '2027-01-01',
      ),
    );

    addTearDown(state.dispose);

    expect(await state.refresh(), isFalse);
    expect(state.status, CatalogStatus.stale);
    expect(state.canCheckout, isFalse);
  });

  test('new WIB business date can recover catalog', () async {
    var now = DateTime.utc(2026, 12, 31, 16, 59, 55);
    var businessDate = '2026-12-31';

    final state = CatalogState(
      clock: () => now,
      loader: () async => catalogAt(now, businessDate),
    );

    addTearDown(state.dispose);

    expect(await state.refresh(), isTrue);

    now = now.add(const Duration(seconds: 6));
    businessDate = '2027-01-01';

    expect(state.canCheckout, isFalse);
    expect(await state.refresh(), isTrue);
    expect(state.canCheckout, isTrue);
    expect(state.snapshot?.businessDate, businessDate);
  });
}
