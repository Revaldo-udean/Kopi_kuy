import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_kuy/services/order_service.dart';

const productId = '11111111-1111-4111-8111-111111111111';
const otherId = '22222222-2222-4222-8222-222222222222';

Map<String, dynamic> item({
  Object? id = productId,
  Object? sku = 'COFFEE',
  Object? qty = 2,
}) =>
    {
      'productId': id,
      'sku': sku,
      'qty': qty,
      'name': 'Coffee',
      'unitPrice': 10000,
      'lineTotal': 20000,
    };

CustomerOrderRecord record(Object? items) => CustomerOrderRecord.fromJson({
      'id': 'synthetic-order',
      'orderNumber': 'SYNTHETIC-001',
      'channel': 'ANTAR_KUY',
      'status': 'COMPLETED',
      'items': items,
    });

void main() {
  test('H01 preserves canonical product identity and quantity', () {
    final result = record([item()]);
    expect(result.hasStructuredItems, isTrue);
    expect(result.items.single.productId, productId);
    expect(result.items.single.sku, 'COFFEE');
    expect(result.items.single.qty, 2);
    expect(result.itemsSummary, '2x Coffee');
  });

  test('H02 preserves multiple distinct products', () {
    final result = record([
      item(),
      item(id: otherId, sku: 'LATTE', qty: 3),
    ]);
    expect(result.items.length, 2);
    expect(result.items.last.qty, 3);
  });

  test('H03 parsed items are immutable', () {
    final result = record([item()]);
    expect(() => result.items.clear(), throwsUnsupportedError);
  });

  test('H04 missing items are not reorderable', () {
    expect(record(null).hasStructuredItems, isFalse);
  });

  test('H05 empty items are not reorderable', () {
    expect(record([]).hasStructuredItems, isFalse);
  });

  test('H06 malformed collection is rejected', () {
    expect(record('Coffee').hasStructuredItems, isFalse);
  });

  test('H07 malformed row invalidates entire collection', () {
    expect(record([item(), 'Coffee']).items, isEmpty);
  });

  test('H08 missing product identity is rejected', () {
    expect(record([item(id: null)]).items, isEmpty);
  });

  test('H09 invalid UUID is rejected', () {
    expect(record([item(id: 'coffee')]).items, isEmpty);
  });

  test('H10 missing SKU is rejected', () {
    expect(record([item(sku: null)]).items, isEmpty);
  });

  test('H11 blank SKU is rejected', () {
    expect(record([item(sku: '')]).items, isEmpty);
  });

  test('H12 whitespace SKU is rejected', () {
    expect(record([item(sku: ' COFFEE ')]).items, isEmpty);
  });

  test('H13 oversized SKU is rejected', () {
    final sku = List.filled(65, 'A').join();
    expect(record([item(sku: sku)]).items, isEmpty);
  });

  test('H14 zero quantity is rejected', () {
    expect(record([item(qty: 0)]).items, isEmpty);
  });

  test('H15 negative quantity is rejected', () {
    expect(record([item(qty: -1)]).items, isEmpty);
  });

  test('H16 fractional quantity is rejected', () {
    expect(record([item(qty: 1.5)]).items, isEmpty);
  });

  test('H17 string quantity is rejected', () {
    expect(record([item(qty: '2')]).items, isEmpty);
  });

  test('H18 unsafe quantity is rejected', () {
    expect(record([item(qty: 9007199254740992)]).items, isEmpty);
  });

  test('H19 duplicate product identity is rejected', () {
    expect(record([item(), item(sku: 'LATTE')]).items, isEmpty);
  });

  test('H20 conflicting SKU is rejected', () {
    expect(record([item(), item(id: otherId)]).items, isEmpty);
  });

  test('H21 malformed second item prevents partial reorder', () {
    expect(record([item(), item(id: null)]).items, isEmpty);
  });

  test('H22 historical price does not affect reorder identity', () {
    final raw = item();
    raw['unitPrice'] = 1;
    raw['lineTotal'] = 2;
    expect(record([raw]).items.single.qty, 2);
  });

  test('H23 UUID case is normalized', () {
    const upper = 'AAAAAAAA-AAAA-4AAA-8AAA-AAAAAAAAAAAA';
    expect(
      record([item(id: upper)]).items.single.productId,
      upper.toLowerCase(),
    );
  });

  test('H24 malformed display fields do not fabricate items', () {
    final raw = item(qty: '2');
    raw['name'] = 123;
    final result = record([raw]);
    expect(result.items, isEmpty);
    expect(result.itemsSummary, 'Pesanan Kopi Kuy');
  });
}
