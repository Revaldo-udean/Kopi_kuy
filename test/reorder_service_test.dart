import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_kuy/models/cart.dart';
import 'package:kopi_kuy/models/catalog_state.dart';
import 'package:kopi_kuy/models/menu_item.dart';
import 'package:kopi_kuy/services/reorder_service.dart';

const coffeeId = '11111111-1111-4111-8111-111111111111';
const latteId = '22222222-2222-4222-8222-222222222222';
const unknownId = '33333333-3333-4333-8333-333333333333';

const coffee = (
  productId: coffeeId,
  sku: 'COFFEE',
  quantity: 2,
);

const latte = (
  productId: latteId,
  sku: 'LATTE',
  quantity: 1,
);

class Harness {
  Harness() {
    catalog = CatalogState(
      loader: load,
      clock: () => now,
    );

    service = ReorderService(
      cart: cart,
      catalog: catalog,
      readToken: readToken,
      isActive: () => active,
    );
  }

  final cart = Cart.instance;
  final now = DateTime.utc(2026, 12, 31, 5);
  late final CatalogState catalog;
  late final ReorderService service;

  String? token = 'synthetic-session-A';
  bool active = true;
  bool failCatalog = false;
  bool failToken = false;
  bool includeCoffee = true;
  bool stale = false;

  int coffeeStock = 5;
  int coffeePrice = 18000;
  int loadCalls = 0;
  int tokenCalls = 0;

  Completer<void>? gate;
  Future<void> Function()? onLoad;
  Future<void> Function()? onToken;

  Map<String, dynamic> product(
    String id,
    String sku,
    int price,
    int stock,
  ) =>
      {
        'id': id,
        'sku': sku,
        'name': sku,
        'category': 'Kopi',
        'price': price,
        'baseUnit': 'CUP',
        'isActive': true,
        'availableQuantity': stock,
        'isAvailable': stock > 0,
      };

  Future<Object?> load() async {
    loadCalls++;

    if (gate != null) {
      await gate!.future;
    }

    await onLoad?.call();

    if (failCatalog) {
      throw StateError('Synthetic catalog failure');
    }

    return {
      'snapshotAt': (stale ? now.subtract(const Duration(minutes: 5)) : now)
          .toIso8601String(),
      'businessDate': '2026-12-31',
      'availabilityScope': 'ELIGIBLE_PUSHCARTS',
      'items': [
        if (includeCoffee)
          product(coffeeId, 'COFFEE', coffeePrice, coffeeStock),
        product(latteId, 'LATTE', 20000, 8),
      ],
    };
  }

  Future<String?> readToken() async {
    tokenCalls++;
    await onToken?.call();

    if (failToken) {
      throw StateError('Synthetic token failure');
    }

    return token;
  }

  Future<ReorderResult> reorder(
    List<ReorderLine> lines, {
    String session = 'synthetic-session-A',
  }) =>
      service.reorder(lines, expectedSession: session);

  String key() => cart.checkoutKeyFor(
        channel: 'ANTAR_KUY',
        customerSession: 'synthetic-session-A',
      );

  void seed() {
    cart.add(menuItems.firstWhere((item) => !item.soldOut));
  }

  void dispose() {
    catalog.dispose();
    cart.resetAccountState();
  }
}

Matcher blocked(ReorderBlockReason reason) => throwsA(
      isA<ReorderBlocked>().having(
        (error) => error.reason,
        'reason',
        reason,
      ),
    );

void main() {
  late Harness h;

  setUp(() {
    Cart.instance.resetAccountState();
    h = Harness();
  });

  tearDown(() => h.dispose());

  test('RO-01 valid reorder replaces previous cart', () async {
    h.seed();
    final result = await h.reorder([coffee]);

    expect(result.quantity, 2);
    expect(h.cart.items.length, 1);
    expect(h.cart.items.keys.single.productId, coffeeId);
    expect(h.cart.count, 2);
  });

  test('RO-02 multiple products are preserved', () async {
    final result = await h.reorder([coffee, latte]);

    expect(result.items.length, 2);
    expect(h.cart.items.length, 2);
    expect(h.cart.count, 3);
  });

  test('RO-03 latest catalog price is authoritative', () async {
    h.coffeePrice = 23000;
    final result = await h.reorder([coffee]);

    expect(result.subtotal, 46000);
    expect(h.cart.total, 46000);
    expect(h.cart.items.keys.single.price, 23000);
  });

  test('RO-04 exact requested quantity is retained', () async {
    await h.reorder([
      (productId: coffeeId, sku: 'COFFEE', quantity: 5),
    ]);

    expect(h.cart.count, 5);
    expect(h.loadCalls, 1);
  });

  test('RO-05 empty history is rejected before refresh', () async {
    await expectLater(
      h.reorder([]),
      blocked(ReorderBlockReason.invalidHistory),
    );

    expect(h.loadCalls, 0);
  });

  test('RO-06 malformed identity is rejected', () async {
    await expectLater(
      h.reorder([
        (productId: 'invalid', sku: 'COFFEE', quantity: 1),
      ]),
      blocked(ReorderBlockReason.invalidHistory),
    );
  });

  test('RO-07 duplicate identity is rejected', () async {
    await expectLater(
      h.reorder([coffee, coffee]),
      blocked(ReorderBlockReason.invalidHistory),
    );
  });

  test('RO-08 invalid quantity is rejected', () async {
    for (final quantity in [0, -1, 9007199254740992]) {
      await expectLater(
        h.reorder([
          (
            productId: coffeeId,
            sku: 'COFFEE',
            quantity: quantity,
          ),
        ]),
        blocked(ReorderBlockReason.invalidHistory),
      );
    }
  });

  test('RO-09 removed product is rejected', () async {
    h.includeCoffee = false;

    await expectLater(
      h.reorder([coffee]),
      blocked(ReorderBlockReason.productUnavailable),
    );
  });

  test('RO-10 UUID and SKU conflict is rejected', () async {
    await expectLater(
      h.reorder([
        (productId: unknownId, sku: 'COFFEE', quantity: 1),
      ]),
      blocked(ReorderBlockReason.identityConflict),
    );
  });

  test('RO-11 sold-out product is rejected', () async {
    h.coffeeStock = 0;

    await expectLater(
      h.reorder([coffee]),
      blocked(ReorderBlockReason.productUnavailable),
    );
  });

  test('RO-12 insufficient stock is rejected', () async {
    h.coffeeStock = 1;

    await expectLater(
      h.reorder([coffee]),
      blocked(ReorderBlockReason.insufficientStock),
    );
  });

  test('RO-13 catalog network failure is fail-closed', () async {
    h.failCatalog = true;

    await expectLater(
      h.reorder([coffee]),
      blocked(ReorderBlockReason.catalogUnavailable),
    );
  });

  test('RO-14 stale catalog is rejected', () async {
    h.stale = true;

    await expectLater(
      h.reorder([coffee]),
      blocked(ReorderBlockReason.catalogUnavailable),
    );
  });

  test('RO-15 replaced snapshot invalidates reorder', () async {
    h.onToken = () async {
      if (h.tokenCalls == 2) {
        await h.catalog.refresh();
      }
    };

    await expectLater(
      h.reorder([coffee]),
      blocked(ReorderBlockReason.catalogUnavailable),
    );
  });

  test('RO-16 missing session is rejected', () async {
    h.token = null;

    await expectLater(
      h.reorder([coffee]),
      blocked(ReorderBlockReason.invalidSession),
    );
  });

  test('RO-17 history owner mismatch is rejected', () async {
    await expectLater(
      h.reorder([coffee], session: 'synthetic-session-B'),
      blocked(ReorderBlockReason.sessionChanged),
    );

    expect(h.loadCalls, 0);
  });

  test('RO-18 session switch during refresh is rejected', () async {
    h.onLoad = () async {
      h.token = 'synthetic-session-B';
    };

    await expectLater(
      h.reorder([coffee]),
      blocked(ReorderBlockReason.sessionChanged),
    );

    expect(h.cart.isEmpty, isTrue);
  });

  test('RO-19 token reader failure is fail-closed', () async {
    h.failToken = true;

    await expectLater(
      h.reorder([coffee]),
      blocked(ReorderBlockReason.invalidSession),
    );
  });

  test('RO-20 concurrent cart mutation aborts reorder', () async {
    h.onLoad = () async {
      h.seed();
    };

    await expectLater(
      h.reorder([coffee]),
      blocked(ReorderBlockReason.cartChanged),
    );

    expect(h.cart.count, 1);
  });

  test('RO-21 mutation then revert still aborts reorder', () async {
    h.onLoad = () async {
      h.seed();
      h.cart.clear();
    };

    await expectLater(
      h.reorder([coffee]),
      blocked(ReorderBlockReason.cartChanged),
    );

    expect(h.cart.isEmpty, isTrue);
  });

  test('RO-22 inactive caller aborts reorder', () async {
    h.onLoad = () async {
      h.active = false;
    };

    await expectLater(
      h.reorder([coffee]),
      blocked(ReorderBlockReason.cancelled),
    );
  });

  test('RO-23 concurrent reorder is blocked', () async {
    h.gate = Completer<void>();

    final first = h.reorder([coffee]);

    try {
      await expectLater(
        h.reorder([latte]),
        blocked(ReorderBlockReason.busy),
      );
    } finally {
      h.gate!.complete();
      await first;
    }

    expect(h.cart.count, 2);
    expect(h.service.isBusy, isFalse);
  });

  test('RO-24 successful replacement notifies once', () async {
    h.seed();
    var notifications = 0;

    void listener() {
      notifications++;
    }

    h.cart.addListener(listener);

    try {
      await h.reorder([coffee, latte]);
      expect(notifications, 1);
      expect(h.cart.count, 3);
    } finally {
      h.cart.removeListener(listener);
    }
  });

  test('RO-25 invalid second item preserves entire old cart', () async {
    h.seed();
    final before = h.cart.items;

    await expectLater(
      h.reorder([
        coffee,
        (productId: latteId, sku: 'LATTE', quantity: 9),
      ]),
      blocked(ReorderBlockReason.insufficientStock),
    );

    expect(h.cart.items, before);
  });

  test('RO-26 same-demand reorder preserves checkout key', () async {
    await h.reorder([coffee]);
    final before = h.key();

    await h.reorder([coffee]);

    expect(h.key(), before);
  });

  test('RO-33 changed-demand reorder invalidates checkout key', () async {
    await h.reorder([coffee]);
    final before = h.key();

    await h.reorder([latte]);

    expect(h.key(), isNot(before));
  });

  test('RO-34 reordered line sequence preserves checkout key', () async {
    await h.reorder([coffee, latte]);
    final before = h.key();

    await h.reorder([latte, coffee]);

    expect(h.key(), before);
  });

  test('RO-27 failure preserves previous checkout key', () async {
    h.seed();
    final before = h.key();

    h.failCatalog = true;

    await expectLater(
      h.reorder([coffee]),
      blocked(ReorderBlockReason.catalogUnavailable),
    );

    expect(h.key(), before);
  });

  test('RO-28 result collection is immutable', () async {
    final result = await h.reorder([coffee]);

    expect(() => result.items.clear(), throwsUnsupportedError);
  });

  test('RO-29 service can retry after a failed reorder', () async {
    h.failCatalog = true;

    await expectLater(
      h.reorder([coffee]),
      blocked(ReorderBlockReason.catalogUnavailable),
    );

    expect(h.service.isBusy, isFalse);

    h.failCatalog = false;
    await h.reorder([coffee]);

    expect(h.cart.count, 2);
  });

  test('RO-30 catalog session invalidation aborts reorder', () async {
    h.onLoad = () async {
      h.catalog.invalidateSession();
    };

    await expectLater(
      h.reorder([coffee]),
      blocked(ReorderBlockReason.catalogUnavailable),
    );

    expect(h.cart.isEmpty, isTrue);
  });

  test('RO-31 cart mutation during final token read aborts', () async {
    h.onToken = () async {
      if (h.tokenCalls == 2) {
        h.seed();
      }
    };

    await expectLater(
      h.reorder([coffee]),
      blocked(ReorderBlockReason.cartChanged),
    );

    expect(h.cart.count, 1);
  });

  test('RO-32 conflicting duplicate SKU is rejected', () async {
    await expectLater(
      h.reorder([
        coffee,
        (productId: latteId, sku: 'COFFEE', quantity: 1),
      ]),
      blocked(ReorderBlockReason.invalidHistory),
    );
  });
}
