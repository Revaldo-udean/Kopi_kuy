import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_kuy/models/cart.dart';
import 'package:kopi_kuy/models/cart_catalog.dart';
import 'package:kopi_kuy/models/catalog_state.dart';
import 'package:kopi_kuy/models/menu_item.dart';

const idA = '11111111-1111-4111-8111-111111111111';
const idB = '22222222-2222-4222-8222-222222222222';
const idC = '33333333-3333-4333-8333-333333333333';

MenuItem item({
  String? id = idA,
  String sku = 'SKU-A',
  int price = 10000,
  int stock = 10,
}) =>
    MenuItem(
      productId: id,
      sku: sku,
      name: 'Test Coffee',
      category: 'Kopi',
      price: price,
      stock: stock,
      colors: const [
        Color(0xFF795548),
        Color(0xFF000000),
      ],
    );

Map<String, dynamic> product({
  String id = idA,
  String sku = 'SKU-A',
  int price = 15000,
  int stock = 5,
  String name = 'Backend Coffee',
  String category = 'Kopi',
}) =>
    {
      'id': id,
      'sku': sku,
      'name': name,
      'category': category,
      'price': price,
      'baseUnit': 'cup',
      'isActive': true,
      'availableQuantity': stock,
      'isAvailable': stock > 0,
    };

Map<String, dynamic> payload(
  DateTime time,
  List<Map<String, dynamic>> products,
) {
  final local = time.toUtc().add(const Duration(hours: 7));

  return {
    'snapshotAt': time.toUtc().toIso8601String(),
    'businessDate': local.toIso8601String().substring(0, 10),
    'availabilityScope': 'ELIGIBLE_PUSHCARTS',
    'items': products,
  };
}

void main() {
  final cart = Cart.instance;

  late DateTime now;
  late CatalogState state;
  late Future<Object?> Function() loader;

  setUp(() {
    cart.resetAccountState();

    now = DateTime.utc(2026, 12, 31, 5);

    loader = () async => payload(now, [product()]);

    state = CatalogState(
      loader: () => loader(),
      clock: () => now,
    );
  });

  tearDown(() {
    state.dispose();
    cart.resetAccountState();
  });

  Future<void> load(List<Map<String, dynamic>> products) async {
    loader = () async => payload(now, products);
    await state.refresh();
  }

  CartCatalogValidation validate() => validateCartCatalog(cart, state);

  Map<String, int> reconcile() => reconcileCartCatalog(cart, state);

  String key() => cart.checkoutKeyFor(
        channel: 'DELIVERY',
        customerSession: 'synthetic-test-session',
      );

  test('D2-01 reconciles all cart products', () async {
    cart.add(item());
    cart.add(item(id: idB, sku: 'SKU-B'));

    await load([
      product(price: 16000),
      product(id: idB, sku: 'SKU-B', price: 18000),
    ]);

    final changes = reconcile();

    expect(changes, {idA: 10000, idB: 10000});
    expect(cart.items.length, 2);
    expect(cart.count, 2);
    expect(cart.total, 34000);
    expect(validate().canCheckout, isTrue);
  });

  test('D2-02 updates authoritative name and category', () async {
    cart.add(item());

    await load([
      product(name: 'New Coffee', category: 'Non-kopi'),
    ]);

    reconcile();

    expect(cart.items.keys.single.name, 'New Coffee');
    expect(cart.items.keys.single.category, 'Non-kopi');
  });

  test('D2-03 updates price and subtotal', () async {
    cart.add(item());
    cart.add(item());

    await load([product(price: 17000)]);
    reconcile();

    expect(cart.total, 34000);
    expect(cart.count, 2);
    expect(effectiveMenuPrice(cart.items.keys.single), 17000);
  });

  test('D2-04 stock increase allows additional quantity', () async {
    cart.add(item(stock: 1));

    await load([product(stock: 3)]);
    reconcile();

    expect(validate().lines.single.canIncrease, isTrue);

    cart.add(cart.items.keys.single);

    expect(cart.count, 2);
  });

  test('D2-05 stock decrease preserves demand', () async {
    cart.add(item());
    cart.add(item());
    cart.add(item());

    await load([product(stock: 2)]);
    reconcile();

    expect(cart.count, 3);
    expect(cart.items.keys.single.stock, 2);
    expect(validate().canCheckout, isFalse);
    expect(
      validate().lines.single.issue,
      CartCatalogIssue.insufficientStock,
    );
  });

  test('D2-06 quantity equal to stock remains valid', () async {
    cart.add(item());
    cart.add(item());

    await load([product(stock: 2)]);
    reconcile();

    expect(validate().canCheckout, isTrue);
    expect(validate().lines.single.canIncrease, isFalse);
  });

  test('D2-07 sold-out product remains in cart', () async {
    cart.add(item());

    await load([product(stock: 0)]);
    reconcile();

    expect(cart.count, 1);
    expect(cart.items.keys.single.stock, 0);
    expect(validate().canCheckout, isFalse);
    expect(
      validate().lines.single.issue,
      CartCatalogIssue.productUnavailable,
    );
  });

  test('D2-08 removed product remains invalid', () async {
    cart.add(item());

    await load([product(id: idB, sku: 'SKU-B')]);
    reconcile();

    expect(cart.count, 1);
    expect(validate().canCheckout, isFalse);
    expect(
      validate().lines.single.issue,
      CartCatalogIssue.productUnavailable,
    );
  });

  test('D2-09 same UUID with changed SKU is rejected', () async {
    cart.add(item());

    await load([product(sku: 'CHANGED-SKU')]);
    reconcile();

    expect(
      validate().lines.single.issue,
      CartCatalogIssue.identityConflict,
    );
    expect(cart.items.keys.single.effectiveSku, 'SKU-A');
  });

  test('D2-10 same SKU with changed UUID is rejected', () async {
    cart.add(item());

    await load([product(id: idB)]);
    reconcile();

    expect(
      validate().lines.single.issue,
      CartCatalogIssue.identityConflict,
    );
    expect(validate().canCheckout, isFalse);
  });

  test('D2-11 legacy identity blocks checkout', () async {
    cart.add(item(id: null));

    await load([product()]);

    expect(
      validate().lines.single.issue,
      CartCatalogIssue.invalidIdentity,
    );
    expect(validate().canCheckout, isFalse);
  });

  test('D2-12 duplicate UUID from legacy fill is invalid', () async {
    cart.fill([
      (item(), 1),
      (item(price: 12000), 1),
    ]);

    await load([product()]);

    expect(validate().lines.length, 2);
    expect(
      validate().lines.every(
            (line) => line.issue == CartCatalogIssue.identityConflict,
          ),
      isTrue,
    );
  });

  test('D2-13 duplicate SKU from legacy fill is invalid', () async {
    cart.fill([
      (item(), 1),
      (item(id: idB), 1),
    ]);

    await load([product()]);

    expect(validate().canCheckout, isFalse);
    expect(
      validate().lines.every(
            (line) => line.issue == CartCatalogIssue.identityConflict,
          ),
      isTrue,
    );
  });

  test('D2-14 zero quantity blocks checkout', () async {
    cart.fill([(item(), 0)]);

    await load([product()]);

    expect(
      validate().lines.single.issue,
      CartCatalogIssue.invalidQuantity,
    );
  });

  test('D2-15 negative quantity blocks checkout', () async {
    cart.fill([(item(), -1)]);

    await load([product()]);

    expect(
      validate().lines.single.issue,
      CartCatalogIssue.invalidQuantity,
    );
  });

  test('D2-16 unsafe integer quantity blocks checkout', () async {
    cart.fill([(item(), 9007199254740992)]);

    await load([product()]);

    expect(
      validate().lines.single.issue,
      CartCatalogIssue.invalidQuantity,
    );
  });

  test('D2-17 empty cart cannot checkout', () async {
    await load([product()]);

    expect(validate().canCheckout, isFalse);
    expect(validate().lines, isEmpty);
  });

  test('D2-18 empty catalog blocks existing cart', () async {
    cart.add(item());

    await load([]);

    expect(validate().canCheckout, isFalse);
    expect(cart.count, 1);
  });

  test('D2-19 idle catalog blocks checkout', () {
    cart.add(item());

    expect(validate().canCheckout, isFalse);
    expect(
      validate().lines.single.issue,
      CartCatalogIssue.catalogUnavailable,
    );
  });

  test('D2-20 loading catalog blocks checkout', () async {
    cart.add(item());

    final pending = Completer<Object?>();
    loader = () => pending.future;

    final refresh = state.refresh();

    expect(validate().canCheckout, isFalse);

    pending.complete(payload(now, [product()]));
    await refresh;
  });

  test('D2-21 refreshing catalog blocks old snapshot', () async {
    cart.add(item());
    await load([product()]);

    expect(validate().canCheckout, isTrue);

    final pending = Completer<Object?>();
    loader = () => pending.future;

    final refresh = state.refresh();

    expect(validate().canCheckout, isFalse);

    pending.complete(payload(now, [product()]));
    await refresh;

    expect(validate().canCheckout, isTrue);
  });

  test('D2-22 network error blocks checkout', () async {
    cart.add(item());
    await load([product()]);

    loader = () async => throw StateError('Synthetic failure');
    await state.refresh();

    expect(validate().canCheckout, isFalse);
    expect(reconcile(), isEmpty);
  });

  test('D2-23 stale snapshot blocks checkout', () async {
    cart.add(item());
    await load([product()]);

    now = now.add(const Duration(minutes: 2));

    expect(validate().canCheckout, isFalse);
    expect(reconcile(), isEmpty);
  });

  test('D2-24 session invalidation blocks checkout', () async {
    cart.add(item());
    await load([product()]);

    state.invalidateSession();

    expect(validate().canCheckout, isFalse);
  });

  test('D2-25 recovery restores valid checkout', () async {
    cart.add(item());

    await load([product(stock: 0)]);
    reconcile();

    expect(validate().canCheckout, isFalse);

    now = now.add(const Duration(seconds: 1));

    await load([product(stock: 5)]);
    reconcile();

    expect(validate().canCheckout, isTrue);
    expect(cart.count, 1);
  });

  test('D2-26 metadata reconciliation preserves checkout key', () async {
    cart.add(item());

    final original = key();

    await load([product(price: 25000, stock: 3)]);
    reconcile();

    expect(key(), original);
  });

  test('D2-27 demand change invalidates checkout key', () async {
    cart.add(item());

    await load([product()]);
    reconcile();

    final original = key();

    cart.add(cart.items.keys.single);

    expect(key(), isNot(original));
  });

  test('D2-28 price change returns previous price', () async {
    cart.add(item(price: 10000));

    await load([product(price: 18000)]);

    expect(reconcile(), {idA: 10000});
    expect(cart.total, 18000);
  });

  test('D2-29 unchanged reconciliation is a no-op', () async {
    cart.add(item());

    await load([product()]);
    reconcile();

    var notifications = 0;
    void listener() => notifications++;

    cart.addListener(listener);

    try {
      expect(reconcile(), isEmpty);
      expect(notifications, 0);
    } finally {
      cart.removeListener(listener);
    }
  });

  test('D2-30 batch reconciliation notifies once', () async {
    cart.add(item());
    cart.add(item(id: idB, sku: 'SKU-B'));

    await load([
      product(price: 16000),
      product(id: idB, sku: 'SKU-B', price: 17000),
    ]);

    var notifications = 0;
    void listener() => notifications++;

    cart.addListener(listener);

    try {
      reconcile();

      expect(notifications, 1);
      expect(cart.total, 33000);
    } finally {
      cart.removeListener(listener);
    }
  });

  test('D2-31 one invalid line blocks entire checkout', () async {
    cart.add(item());
    cart.add(item(id: idB, sku: 'SKU-B'));

    await load([
      product(),
      product(id: idB, sku: 'SKU-B', stock: 0),
    ]);

    reconcile();

    expect(validate().lines.where((line) => line.isValid).length, 1);
    expect(validate().canCheckout, isFalse);
  });

  test('D2-32 removing invalid product restores checkout', () async {
    cart.add(item());
    cart.add(item(id: idB, sku: 'SKU-B'));

    await load([product()]);
    reconcile();

    expect(validate().canCheckout, isFalse);

    cart.remove(item(id: idB, sku: 'SKU-B'));

    expect(validate().canCheckout, isTrue);
  });

  test('D2-33 reducing excessive demand restores checkout', () async {
    cart.add(item());
    cart.add(item());

    await load([product(stock: 1)]);
    reconcile();

    expect(validate().canCheckout, isFalse);

    cart.remove(cart.items.keys.single);

    expect(validate().canCheckout, isTrue);
    expect(cart.count, 1);
  });

  test('D2-34 stale reconciliation preserves last metadata', () async {
    cart.add(item());

    await load([product(price: 20000)]);
    reconcile();

    now = now.add(const Duration(minutes: 2));

    expect(reconcile(), isEmpty);
    expect(cart.total, 20000);
    expect(validate().canCheckout, isFalse);
  });

  test('D2-35 authoritative metadata bypasses legacy overrides', () {
    applyBackendMenuCatalog([
      {
        'sku': 'SKU-A',
        'name': 'Test Coffee',
        'price': 999,
        'category': 'Legacy Category',
      },
    ]);

    final authoritative = item(price: 23000);

    expect(effectiveMenuPrice(authoritative), 23000);
    expect(effectiveMenuCategory(authoritative), 'Kopi');
  });

  test('D2-36 account reset removes previous cart demand', () async {
    cart.add(item());
    await load([product()]);
    reconcile();

    cart.resetAccountState();
    state.invalidateSession();

    expect(cart.isEmpty, isTrue);
    expect(validate().canCheckout, isFalse);
  });
}
