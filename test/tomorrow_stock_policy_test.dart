import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_kuy/models/tomorrow_stock_policy.dart';

void main() {
  test('complete warehouse snapshot is accepted', () {
    expect(
      hasCompleteTomorrowWarehouseStock(
        {'Americano': 5, 'Kopi Susu': 3},
        {'Americano': 12, 'Kopi Susu': 8},
      ),
      isTrue,
    );
  });

  test('missing or empty warehouse snapshot fails closed', () {
    expect(
      hasCompleteTomorrowWarehouseStock({'Americano': 3}, {}),
      isFalse,
    );
    expect(
      hasCompleteTomorrowWarehouseStock(
        {'Americano': 3, 'Kopi Susu': 2},
        {'Americano': 10},
      ),
      isFalse,
    );
  });

  test('negative warehouse balance fails closed', () {
    expect(
      hasCompleteTomorrowWarehouseStock(
        {'Americano': 2},
        {'Americano': -1},
      ),
      isFalse,
    );
  });

  test('invalid request data fails closed', () {
    expect(
      hasCompleteTomorrowWarehouseStock(
        {},
        {'Americano': 10},
      ),
      isFalse,
    );
    expect(
      hasCompleteTomorrowWarehouseStock(
        {'Americano': 0},
        {'Americano': 10},
      ),
      isFalse,
    );
    expect(
      hasCompleteTomorrowWarehouseStock(
        {'': 2},
        {'': 10},
      ),
      isFalse,
    );
  });

  test('zero stock is valid evidence, not sufficient allocation', () {
    expect(
      hasCompleteTomorrowWarehouseStock(
        {'Americano': 5},
        {'Americano': 0},
      ),
      isTrue,
    );
  });
}
