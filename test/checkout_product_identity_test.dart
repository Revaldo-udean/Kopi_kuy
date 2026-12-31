import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_kuy/services/catalog_service.dart';
import 'package:kopi_kuy/services/checkout_preflight.dart';

void main() {
  const coffeeId = '11111111-1111-4111-8111-111111111111';
  const latteId = '22222222-2222-4222-8222-222222222222';

  CheckoutPreflightResult prepared({
    required Map<String, int> demand,
    required Map<String, String> productIds,
  }) {
    return CheckoutPreflightResult(
      token: 'synthetic-session',
      channel: 'ANTAR_KUY',
      fingerprint: 'synthetic-fingerprint',
      demand: demand,
      productIds: productIds,
      eligibility: CatalogEligibilitySnapshot(
        snapshotAt: DateTime.utc(2026, 12, 31, 10),
        pushcarts: [
          const EligiblePushcart(
            id: '33333333-3333-4333-8333-333333333333',
            code: '503',
          ),
        ],
      ),
    );
  }

  test('UUID01 preserves exact SKU and UUID association', () {
    final result = prepared(
      demand: {'COFFEE': 2, 'LATTE': 3},
      productIds: {'COFFEE': coffeeId, 'LATTE': latteId},
    );

    expect(result.productIds['COFFEE'], coffeeId);
    expect(result.productIds['LATTE'], latteId);
    expect(result.demand['COFFEE'], 2);
    expect(result.demand['LATTE'], 3);
  });

  test('UUID02 demand is immutable', () {
    final result = prepared(
      demand: {'COFFEE': 2},
      productIds: {'COFFEE': coffeeId},
    );

    expect(
      () => result.demand['COFFEE'] = 9,
      throwsUnsupportedError,
    );
  });

  test('UUID03 product identity map is immutable', () {
    final result = prepared(
      demand: {'COFFEE': 2},
      productIds: {'COFFEE': coffeeId},
    );

    expect(
      () => result.productIds['COFFEE'] = latteId,
      throwsUnsupportedError,
    );
  });

  test('UUID04 source map mutation cannot change prepared demand', () {
    final demand = {'COFFEE': 2};

    final result = prepared(
      demand: demand,
      productIds: {'COFFEE': coffeeId},
    );

    demand['COFFEE'] = 99;
    demand['LATTE'] = 1;

    expect(result.demand, {'COFFEE': 2});
  });

  test('UUID05 source map mutation cannot change prepared UUID', () {
    final ids = {'COFFEE': coffeeId};

    final result = prepared(
      demand: {'COFFEE': 2},
      productIds: ids,
    );

    ids['COFFEE'] = latteId;
    ids['LATTE'] = latteId;

    expect(result.productIds, {'COFFEE': coffeeId});
  });

  test('UUID06 source map clear cannot erase prepared checkout', () {
    final demand = {'COFFEE': 2};
    final ids = {'COFFEE': coffeeId};

    final result = prepared(
      demand: demand,
      productIds: ids,
    );

    demand.clear();
    ids.clear();

    expect(result.demand, {'COFFEE': 2});
    expect(result.productIds, {'COFFEE': coffeeId});
    expect(result.token, 'synthetic-session');
    expect(result.channel, 'ANTAR_KUY');
  });
}
