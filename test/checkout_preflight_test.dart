import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_kuy/models/cart.dart';
import 'package:kopi_kuy/models/catalog_state.dart';
import 'package:kopi_kuy/models/menu_item.dart';
import 'package:kopi_kuy/services/catalog_service.dart';
import 'package:kopi_kuy/services/checkout_preflight.dart';

const idA = '11111111-1111-4111-8111-111111111111';
const idB = '22222222-2222-4222-8222-222222222222';
const cartId = '33333333-3333-4333-8333-333333333333';

class PreflightHarness {
  final cart = Cart.instance;

  DateTime now = DateTime.utc(2026, 12, 31, 5);

  String? token = 'synthetic-session-A';
  String channel = 'ANTAR_KUY';

  bool active = true;
  bool catalogFails = false;
  bool eligibilityFails = false;
  bool tokenFails = false;
  bool removed = false;
  bool eligible = true;

  int price = 15000;
  int stock = 5;
  int catalogCalls = 0;
  int eligibilityCalls = 0;
  int tokenCalls = 0;

  Duration eligibilityOffset = Duration.zero;

  Map<String, int>? receivedDemand;

  Future<void> Function()? onCatalog;
  Future<void> Function()? onEligibility;
  Future<void> Function()? onToken;

  late final CatalogState state = CatalogState(
    clock: () => now,
    loader: () async {
      catalogCalls++;

      if (onCatalog != null) {
        await onCatalog!();
      }

      if (catalogFails) {
        throw StateError('Synthetic catalog failure');
      }

      return payload();
    },
  );

  late final CheckoutPreflight service = CheckoutPreflight(
    cart: cart,
    catalog: state,
    readToken: () async {
      tokenCalls++;

      if (onToken != null) {
        await onToken!();
      }

      if (tokenFails) {
        throw StateError('Synthetic session failure');
      }

      return token;
    },
    loadEligibility: (demand) async {
      eligibilityCalls++;
      receivedDemand = Map.of(demand);

      if (onEligibility != null) {
        await onEligibility!();
      }

      if (eligibilityFails) {
        throw StateError('Synthetic eligibility failure');
      }

      return CatalogEligibilitySnapshot(
        snapshotAt: now.add(eligibilityOffset),
        pushcarts: [
          if (eligible)
            const EligiblePushcart(
              id: cartId,
              code: 'SYNTHETIC-CART',
            ),
        ],
      );
    },
    readChannel: () => channel,
    isActive: () => active,
    clock: () => now,
  );

  MenuItem item({
    String id = idA,
    String sku = 'SKU-A',
  }) =>
      MenuItem(
        productId: id,
        sku: sku,
        name: 'Synthetic Coffee',
        category: 'Kopi',
        price: 10000,
        stock: 10,
        colors: const [
          Color(0xFF795548),
          Color(0xFF000000),
        ],
      );

  Map<String, dynamic> product(
    String id,
    String sku,
    int quantity,
  ) =>
      {
        'id': id,
        'sku': sku,
        'name': 'Backend Coffee',
        'category': 'Kopi',
        'price': price,
        'baseUnit': 'CUP',
        'isActive': true,
        'availableQuantity': quantity,
        'isAvailable': quantity > 0,
      };

  Map<String, dynamic> payload() => {
        'snapshotAt': now.toIso8601String(),
        'businessDate': '2026-12-31',
        'availabilityScope': 'ELIGIBLE_PUSHCARTS',
        'items': [
          if (!removed) product(idA, 'SKU-A', stock),
          product(idB, 'SKU-B', 8),
        ],
      };

  void add({int quantity = 1}) {
    for (var i = 0; i < quantity; i++) {
      cart.add(item());
    }
  }

  String key() => cart.checkoutKeyFor(
        channel: channel,
        customerSession: token ?? '',
      );
}

Matcher blocked(CheckoutBlockReason reason) => isA<CheckoutBlocked>().having(
      (error) => error.reason,
      'reason',
      reason,
    );

void main() {
  late PreflightHarness h;

  setUp(() {
    Cart.instance.resetAccountState();
    h = PreflightHarness();
  });

  tearDown(() {
    h.state.dispose();
    Cart.instance.resetAccountState();
  });

  test('PF-01 valid delivery checkout', () async {
    h.add(quantity: 2);

    final result = await h.service.prepare();

    expect(result.token, h.token);
    expect(result.channel, 'ANTAR_KUY');
    expect(result.demand, {'SKU-A': 2});
    expect(result.productIds, {'SKU-A': idA});
    expect(result.eligibility.pushcarts.single.id, cartId);
    expect(h.catalogCalls, 1);
    expect(h.eligibilityCalls, 1);
  });

  test('PF-02 valid pickup checkout', () async {
    h.channel = 'PICKUP_OR_DIRECT';
    h.add();

    final result = await h.service.prepare();

    expect(result.channel, 'PICKUP_OR_DIRECT');
    expect(result.demand, {'SKU-A': 1});
  });

  test('PF-03 existing fresh catalog still refreshes', () async {
    h.add();
    await h.state.refresh();

    expect(h.catalogCalls, 1);

    await h.service.prepare();

    expect(h.catalogCalls, 2);
  });

  test('PF-04 authoritative price reconciliation', () async {
    h.add(quantity: 2);

    await h.service.prepare();

    expect(h.cart.total, 30000);
    expect(h.cart.count, 2);
  });

  test('PF-05 metadata refresh preserves idempotency key', () async {
    h.add();
    final before = h.key();

    await h.service.prepare();

    expect(h.key(), before);
  });

  test('PF-06 full mixed-product demand sent together', () async {
    h.add(quantity: 2);
    h.cart.add(h.item(id: idB, sku: 'SKU-B'));

    final result = await h.service.prepare();

    expect(h.receivedDemand, {
      'SKU-A': 2,
      'SKU-B': 1,
    });

    expect(result.demand, h.receivedDemand);
    expect(result.productIds, {'SKU-A': idA, 'SKU-B': idB});
    expect(h.eligibilityCalls, 1);
  });

  test('PF-07 returned demand is immutable', () async {
    h.add();

    final result = await h.service.prepare();

    expect(
      () => result.demand['SKU-A'] = 99,
      throwsUnsupportedError,
    );
  });

  test('PF-08 missing session blocks before refresh', () async {
    h.add();
    h.token = null;

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.invalidSession)),
    );

    expect(h.catalogCalls, 0);
    expect(h.eligibilityCalls, 0);
  });

  test('PF-09 blank session blocks checkout', () async {
    h.add();
    h.token = '   ';

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.invalidSession)),
    );

    expect(h.eligibilityCalls, 0);
  });

  test('PF-10 token storage failure is fail-closed', () async {
    h.add();
    h.tokenFails = true;

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.invalidSession)),
    );

    expect(h.catalogCalls, 0);
  });

  test('PF-11 unsupported channel blocks checkout', () async {
    h.add();
    h.channel = 'INVALID';

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.channelChanged)),
    );

    expect(h.catalogCalls, 0);
  });

  test('PF-12 inactive caller blocks checkout', () async {
    h.add();
    h.active = false;

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.cancelled)),
    );

    expect(h.catalogCalls, 0);
  });

  test('PF-13 failed mandatory refresh blocks old snapshot', () async {
    h.add();
    await h.state.refresh();

    h.catalogFails = true;

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.catalogUnavailable)),
    );

    expect(h.eligibilityCalls, 0);
  });

  test('PF-14 removed product blocks checkout', () async {
    h.add();
    h.removed = true;

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.invalidCart)),
    );

    expect(h.cart.count, 1);
    expect(h.eligibilityCalls, 0);
  });

  test('PF-15 sold-out product blocks checkout', () async {
    h.add();
    h.stock = 0;

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.invalidCart)),
    );

    expect(h.cart.count, 1);
    expect(h.eligibilityCalls, 0);
  });

  test('PF-16 insufficient stock preserves requested demand', () async {
    h.add(quantity: 3);
    h.stock = 2;

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.invalidCart)),
    );

    expect(h.cart.count, 3);
    expect(h.eligibilityCalls, 0);
  });

  test('PF-17 empty cart blocks checkout', () async {
    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.invalidCart)),
    );

    expect(h.eligibilityCalls, 0);
  });

  test('PF-18 empty eligibility blocks aggregate-stock checkout', () async {
    h.add();
    h.eligible = false;

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.noEligiblePushcart)),
    );

    expect(h.eligibilityCalls, 1);
    expect(h.cart.count, 1);
  });

  test('PF-19 eligibility request failure is fail-closed', () async {
    h.add();
    h.eligibilityFails = true;

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.eligibilityUnavailable)),
    );

    expect(h.cart.count, 1);
  });

  test('PF-20 stale eligibility response blocks checkout', () async {
    h.add();
    h.eligibilityOffset = const Duration(seconds: -61);

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.eligibilityUnavailable)),
    );
  });

  test('PF-21 excessive future timestamp blocks checkout', () async {
    h.add();
    h.eligibilityOffset = const Duration(seconds: 6);

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.eligibilityUnavailable)),
    );
  });

  test('PF-22 cart changes during catalog refresh', () async {
    h.add();

    h.onCatalog = () async {
      h.cart.add(h.item());
    };

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.cartChanged)),
    );

    expect(h.eligibilityCalls, 0);
  });

  test('PF-23 cart changes during eligibility request', () async {
    h.add();

    h.onEligibility = () async {
      h.cart.add(h.item());
    };

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.cartChanged)),
    );
  });

  test('PF-24 session changes during catalog refresh', () async {
    h.add();

    h.onCatalog = () async {
      h.token = 'synthetic-session-B';
    };

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.sessionChanged)),
    );

    expect(h.eligibilityCalls, 0);
  });

  test('PF-25 session changes during eligibility request', () async {
    h.add();

    h.onEligibility = () async {
      h.token = 'synthetic-session-B';
    };

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.sessionChanged)),
    );
  });

  test('PF-26 logout during eligibility request', () async {
    h.add();

    h.onEligibility = () async {
      h.token = null;
    };

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.sessionChanged)),
    );
  });

  test('PF-27 channel changes during eligibility request', () async {
    h.add();

    h.onEligibility = () async {
      h.channel = 'PICKUP_OR_DIRECT';
    };

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.channelChanged)),
    );
  });

  test('PF-28 delivery details change during request', () async {
    h.add();

    h.onEligibility = () async {
      h.cart.setPoint(
        'Synthetic lobby',
        'Synthetic address',
        'Synthetic note',
      );
    };

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.cartChanged)),
    );
  });

  test('PF-29 caller disposed during eligibility request', () async {
    h.add();

    h.onEligibility = () async {
      h.active = false;
    };

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.cancelled)),
    );
  });

  test('PF-30 catalog invalidation during eligibility request', () async {
    h.add();

    h.onEligibility = () async {
      h.state.invalidateSession();
    };

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.catalogUnavailable)),
    );
  });

  test('PF-31 catalog replaced during eligibility request', () async {
    h.add();

    h.onEligibility = () async {
      h.now = h.now.add(const Duration(seconds: 1));
      await h.state.refresh();
    };

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.catalogUnavailable)),
    );
  });

  test('PF-32 same demand retry preserves key after failure', () async {
    h.add();

    final originalKey = h.key();

    h.eligibilityFails = true;

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.eligibilityUnavailable)),
    );

    expect(h.key(), originalKey);

    h.eligibilityFails = false;

    await h.service.prepare();

    expect(h.key(), originalKey);
    expect(h.eligibilityCalls, 2);
  });

  test('PF-33 fingerprint changes when demand changes', () {
    h.add();

    final before = checkoutDemandFingerprint(h.cart);

    h.cart.add(h.item());

    expect(
      checkoutDemandFingerprint(h.cart),
      isNot(before),
    );
  });

  test('PF-34 fingerprint ignores authoritative metadata changes', () async {
    h.add();

    final before = checkoutDemandFingerprint(h.cart);

    await h.service.prepare();

    expect(
      checkoutDemandFingerprint(h.cart),
      before,
    );
  });

  test('PF-35 pending eligibility does not complete early', () async {
    h.add();

    final entered = Completer<void>();
    final release = Completer<void>();

    h.onEligibility = () async {
      entered.complete();
      await release.future;
    };

    var completed = false;

    final request = h.service.prepare().then((result) {
      completed = true;
      return result;
    });

    await entered.future;

    expect(completed, isFalse);

    release.complete();

    final result = await request;

    expect(completed, isTrue);
    expect(result.demand, {'SKU-A': 1});
  });

  test('PF-36 cart change during final session read blocks', () async {
    h.add();

    h.onToken = () async {
      if (h.tokenCalls == 3) {
        h.cart.add(h.item());
      }
    };

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.cartChanged)),
    );

    expect(h.tokenCalls, 3);
  });

  test('PF-37 mutation then revert during catalog refresh blocks', () async {
    h.add();

    h.onCatalog = () async {
      h.cart.add(h.item());
      h.cart.remove(h.item());
    };

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.cartChanged)),
    );

    expect(h.cart.count, 1);
  });

  test('PF-38 mutation then revert during eligibility blocks', () async {
    h.add();

    h.onEligibility = () async {
      h.cart.add(h.item());
      h.cart.remove(h.item());
    };

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.cartChanged)),
    );

    expect(h.cart.count, 1);
  });

  test('PF-39 mutation then revert during final session read blocks', () async {
    h.add();

    h.onToken = () async {
      if (h.tokenCalls == 3) {
        h.cart.add(h.item());
        h.cart.remove(h.item());
      }
    };

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.cartChanged)),
    );

    expect(h.cart.count, 1);
  });

  test('PF-40 metadata-only reconciliation remains permitted', () async {
    h.add();
    final fingerprint = checkoutDemandFingerprint(h.cart);
    final key = h.key();

    h.price = 25000;

    final result = await h.service.prepare();

    expect(result.fingerprint, fingerprint);
    expect(result.productIds, {'SKU-A': idA});
    expect(h.cart.total, 25000);
    expect(h.key(), key);
  });

  test('PF-41 failed mutation guard does not poison later retry', () async {
    h.add();

    h.onEligibility = () async {
      h.cart.add(h.item());
      h.cart.remove(h.item());
    };

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.cartChanged)),
    );

    h.onEligibility = null;

    final result = await h.service.prepare();

    expect(result.demand, {'SKU-A': 1});
    expect(result.productIds, {'SKU-A': idA});
  });

  test('PF-42 mutation then revert during initial session read blocks',
      () async {
    h.add();

    h.onToken = () async {
      if (h.tokenCalls == 1) {
        h.cart.add(h.item());
        h.cart.remove(h.item());
      }
    };

    await expectLater(
      h.service.prepare(),
      throwsA(blocked(CheckoutBlockReason.cartChanged)),
    );
  });
}
