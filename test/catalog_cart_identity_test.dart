import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_kuy/models/cart.dart';
import 'package:kopi_kuy/models/menu_item.dart';

const idA = '00000000-0000-4000-8000-000000000001';
const idB = '00000000-0000-4000-8000-000000000002';

MenuItem product({
  String id = idA,
  String sku = 'COFFEE',
  int price = 15000,
  int stock = 5,
}) =>
    MenuItem(
      productId: id,
      sku: sku,
      name: 'Coffee',
      category: 'Kopi',
      price: price,
      stock: stock,
      colors: const [Color(0xFF795548), Color(0xFF000000)],
    );

void main() {
  final cart = Cart.instance;

  String key() => cart.checkoutKeyFor(
        channel: 'ANTAR_KUY',
        customerSession: 'test-customer',
      );

  setUp(() {
    cart.resetAccountState();
  });

  tearDown(() {
    cart.resetAccountState();
  });

  test('same UUID across objects uses one cart line', () {
    cart.add(product());
    cart.add(product());

    expect(cart.items.length, 1);
    expect(cart.qty(product()), 2);
    expect(cart.count, 2);
  });

  test('UUID comparison is case insensitive', () {
    const id = 'abcdefab-0000-4000-8000-000000000001';

    cart.add(product(id: id));
    cart.add(product(id: id.toUpperCase()));

    expect(cart.items.length, 1);
    expect(cart.count, 2);
  });

  test('distinct products remain distinct', () {
    cart.add(product());
    cart.add(product(id: idB, sku: 'MATCHA'));

    expect(cart.items.length, 2);
  });

  test('same UUID with conflicting SKU is rejected', () {
    cart.add(product());
    final original = key();

    cart.add(product(sku: 'MATCHA'));

    expect(cart.count, 1);
    expect(key(), original);
  });

  test('same SKU with conflicting UUID is rejected', () {
    cart.add(product());
    cart.add(product(id: idB));

    expect(cart.items.length, 1);
    expect(cart.count, 1);
  });

  test('backend SKU preserves original case', () {
    expect(product(sku: 'Coffee-01').effectiveSku, 'Coffee-01');
  });

  test('remove resolves stable UUID', () {
    cart.add(product());
    cart.add(product());

    cart.remove(product());

    expect(cart.count, 1);
    expect(cart.items.length, 1);
  });

  test('removing missing item preserves checkout key', () {
    cart.add(product());
    final original = key();

    cart.remove(product(id: idB, sku: 'MATCHA'));

    expect(key(), original);
    expect(cart.count, 1);
  });

  test('metadata refresh updates price without changing quantity', () {
    cart.add(product());
    cart.add(product());

    expect(
      cart.refreshProductMetadata(product(price: 18000)),
      isTrue,
    );

    expect(cart.count, 2);
    expect(cart.items.length, 1);
    expect(cart.total, 36000);
  });

  test('metadata refresh preserves checkout key', () {
    cart.add(product());
    final original = key();

    cart.refreshProductMetadata(
      product(price: 18000, stock: 3),
    );

    expect(key(), original);
  });

  test('stock drop preserves existing demand', () {
    cart.add(product());
    cart.add(product());

    cart.refreshProductMetadata(product(stock: 1));

    expect(cart.count, 2);
    expect(cart.items.keys.single.stock, 1);
  });

  test('stock drop blocks additional quantity', () {
    cart.add(product());
    cart.add(product());

    cart.refreshProductMetadata(product(stock: 1));

    cart.add(product(stock: 5));

    expect(cart.count, 2);
  });

  test('sold-out metadata blocks additional quantity', () {
    cart.add(product());

    cart.refreshProductMetadata(product(stock: 0));
    cart.add(product());

    expect(cart.count, 1);
    expect(cart.items.keys.single.soldOut, isTrue);
  });

  test('metadata refresh rejects conflicting SKU', () {
    cart.add(product());

    expect(
      cart.refreshProductMetadata(product(sku: 'MATCHA')),
      isFalse,
    );

    expect(cart.items.keys.single.effectiveSku, 'COFFEE');
  });

  test('metadata refresh rejects unknown UUID', () {
    cart.add(product());

    expect(
      cart.refreshProductMetadata(
        product(id: idB, sku: 'MATCHA'),
      ),
      isFalse,
    );

    expect(cart.count, 1);
  });

  test('metadata refresh does not create missing cart lines', () {
    expect(cart.refreshProductMetadata(product()), isFalse);
    expect(cart.isEmpty, isTrue);
  });

  test('legacy MenuItem remains compatible', () {
    final legacy = menuItems.first;

    cart.add(legacy);

    expect(cart.qty(legacy), 1);

    cart.remove(legacy);

    expect(cart.isEmpty, isTrue);
  });

  test('legacy item cannot duplicate authoritative SKU', () {
    final legacy = menuItems.first;

    cart.add(product(sku: legacy.effectiveSku));
    cart.add(legacy);

    expect(cart.count, 1);
    expect(cart.items.length, 1);
  });

  test('changed demand creates new checkout key', () {
    cart.add(product());
    final original = key();

    cart.add(product());

    expect(key(), isNot(original));
  });

  test('exact conflicting cart entry can be removed', () {
    final original = menuItems.first;
    final first = MenuItem(
      name: original.name,
      price: 15000,
      stock: 10,
      category: original.category,
      image: original.image,
      colors: original.colors,
      productId: '11111111-1111-4111-8111-111111111111',
      sku: 'CONFLICT',
    );
    final second = MenuItem(
      name: original.name,
      price: 18000,
      stock: 10,
      category: original.category,
      image: original.image,
      colors: original.colors,
      productId: '22222222-2222-4222-8222-222222222222',
      sku: 'CONFLICT',
    );
    final cart = Cart.instance;

    cart.fill([(first, 1), (second, 1)]);
    cart.remove(second);

    expect(cart.items.length, 1);
    expect(cart.items.containsKey(first), isTrue);
    expect(cart.items.containsKey(second), isFalse);
  });

  test('external conflicting object cannot remove stored product', () {
    final original = menuItems.first;
    final first = MenuItem(
      name: original.name,
      price: 15000,
      stock: 10,
      category: original.category,
      image: original.image,
      colors: original.colors,
      productId: '11111111-1111-4111-8111-111111111111',
      sku: 'CONFLICT',
    );
    final external = MenuItem(
      name: original.name,
      price: 15000,
      stock: 10,
      category: original.category,
      image: original.image,
      colors: original.colors,
      productId: '11111111-1111-4111-8111-111111111111',
      sku: 'DIFFERENT',
    );
    final cart = Cart.instance;

    cart.fill([(first, 1)]);
    cart.remove(external);

    expect(cart.items.length, 1);
    expect(cart.items[first], 1);
  });

  test('account reset clears authoritative products', () {
    cart.add(product());

    cart.resetAccountState();

    expect(cart.isEmpty, isTrue);
    expect(cart.qty(product()), 0);
  });
}
