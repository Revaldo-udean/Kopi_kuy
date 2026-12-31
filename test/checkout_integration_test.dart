// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kopi_kuy/core/routes/app_routes.dart';
import 'package:kopi_kuy/core/services/api_client.dart';
import 'package:kopi_kuy/models/cart.dart';
import 'package:kopi_kuy/models/gerobak_state.dart';
import 'package:kopi_kuy/models/catalog_state.dart';
import 'package:kopi_kuy/models/menu_item.dart';
import 'package:kopi_kuy/screens/order/cart_screen.dart';
import 'package:kopi_kuy/services/catalog_service.dart';

const productId = '11111111-1111-4111-8111-111111111111';
const pushcartId = '22222222-2222-4222-8222-222222222222';
const sku = 'SYNTHETIC-COFFEE';

class CheckoutHarness {
  final now = DateTime.utc(2026, 12, 31, 5);

  int stock = 5;
  int price = 15000;

  Completer<void>? eligibilityGate;
  Completer<void>? orderGate;
  int catalogCalls = 0;
  int eligibilityCalls = 0;
  int responseStatus = 201;

  bool eligible = true;
  bool eligibilityFailure = false;
  bool switchSession = false;
  bool malformedResponse = false;

  String token = 'synthetic-session-A';

  final requests = <http.Request>[];
  final events = <String>[];

  late final CatalogState state = CatalogState(
    clock: () => now,
    loader: () async {
      catalogCalls++;
      events.add('catalog');
      return {
        'snapshotAt': now.toIso8601String(),
        'businessDate': '2026-12-31',
        'availabilityScope': 'ELIGIBLE_PUSHCARTS',
        'items': [
          {
            'id': productId,
            'sku': sku,
            'name': 'Synthetic Coffee',
            'category': 'Kopi',
            'price': price,
            'baseUnit': 'CUP',
            'isActive': true,
            'availableQuantity': stock,
            'isAvailable': stock > 0,
          },
        ],
      };
    },
  );

  Future<CatalogEligibilitySnapshot> eligibility(
    Map<String, int> demand,
  ) async {
    eligibilityCalls++;
    events.add('eligibility');
    expect(demand, {sku: 1});

    final gate = eligibilityGate;
    if (gate != null) {
      await gate.future;
    }

    if (eligibilityFailure) {
      throw StateError('Synthetic eligibility failure');
    }

    if (switchSession) {
      token = 'synthetic-session-B';
    }

    return CatalogEligibilitySnapshot(
      snapshotAt: now,
      pushcarts: [
        if (eligible)
          const EligiblePushcart(
            id: pushcartId,
            code: 'SYNTHETIC-CART',
          ),
      ],
    );
  }

  ApiClient createApi() {
    return ApiClient(
      client: MockClient((request) async {
        requests.add(request);
        events.add('order');

        final gate = orderGate;
        if (gate != null) {
          await gate.future;
        }

        return http.Response(
          jsonEncode(
            responseStatus >= 400
                ? {'message': 'Synthetic failure'}
                : malformedResponse
                    ? {
                        'order': {'id': ''}
                      }
                    : {
                        'order': {
                          'id': 'synthetic-order',
                          'orderNumber': 'SYNTHETIC-001',
                          'channel': (jsonDecode(request.body)
                              as Map<String, dynamic>)['channel'],
                          'status': 'CREATED',
                          'subtotal': price,
                          'discount': 0,
                          'totalAmount': price,
                        },
                      },
          ),
          responseStatus,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
  }
}

void main() {
  final cart = Cart.instance;
  late CheckoutHarness harness;

  setUp(() {
    cart.resetAccountState();
    GerobakState.instance.resetAccountState();
    harness = CheckoutHarness();
  });

  tearDown(() {
    cart.resetAccountState();
    GerobakState.instance.resetAccountState();
  });

  Future<void> mount(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    cart.add(
      const MenuItem(
        productId: productId,
        sku: sku,
        name: 'Synthetic Coffee',
        category: 'Kopi',
        price: 15000,
        stock: 5,
        colors: [Color(0xFF795548), Color(0xFF000000)],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CartScreen(
          catalogState: harness.state,
          readCheckoutToken: () async => harness.token,
          loadCheckoutEligibility: harness.eligibility,
          checkoutApiFactory: harness.createApi,
          checkoutClock: () => harness.now,
        ),
        routes: {
          AppRoutes.pilihGerobak: (_) =>
              const Scaffold(body: Text('SYNTHETIC_DESTINATION')),
          AppRoutes.payment: (_) => const Scaffold(
                body: Column(
                  children: [
                    Text('SYNTHETIC_DESTINATION'),
                    Text('SYNTHETIC_PAYMENT_ROUTE'),
                  ],
                ),
              ),
        },
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Lanjut Bayar'), findsOneWidget);
  }

  Future<void> submit(WidgetTester tester) async {
    final button = find.text('Lanjut Bayar');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    harness.state.dispose();
    expect(tester.takeException(), isNull);
  }

  void expectNoNavigation() {
    expect(find.text('SYNTHETIC_DESTINATION'), findsNothing);
  }

  testWidgets('INT-01 valid checkout sends one prepared order', (tester) async {
    await mount(tester);
    final initialCalls = harness.catalogCalls;

    await submit(tester);

    expect(harness.catalogCalls, greaterThan(initialCalls));
    expect(harness.eligibilityCalls, 1);
    expect(harness.requests, hasLength(1));

    final request = harness.requests.single;

    expect(request.method, 'POST');
    expect(request.url.path, endsWith('/orders'));
    expect(
      request.headers['authorization'],
      'Bearer synthetic-session-A',
    );
    expect(request.headers['x-idempotency-key'], isNotEmpty);

    final body = jsonDecode(request.body) as Map<String, dynamic>;

    expect(body['items'], [
      {'productId': productId, 'sku': sku, 'qty': 1},
    ]);
    expect(
      body['channel'],
      anyOf('ANTAR_KUY', 'PICKUP_OR_DIRECT'),
    );

    expect(
      harness.events.lastIndexOf('catalog'),
      lessThan(harness.events.indexOf('eligibility')),
    );
    expect(
      harness.events.indexOf('eligibility'),
      lessThan(harness.events.indexOf('order')),
    );

    expect(find.text('SYNTHETIC_DESTINATION'), findsOneWidget);

    await finish(tester);
  });

  testWidgets('INT-02 no eligible pushcart blocks order', (tester) async {
    await mount(tester);
    harness.eligible = false;

    await submit(tester);

    expect(harness.eligibilityCalls, 1);
    expect(harness.requests, isEmpty);
    expectNoNavigation();

    await finish(tester);
  });

  testWidgets('INT-03 eligibility failure blocks order', (tester) async {
    await mount(tester);
    harness.eligibilityFailure = true;

    await submit(tester);

    expect(harness.eligibilityCalls, 1);
    expect(harness.requests, isEmpty);
    expectNoNavigation();

    await finish(tester);
  });

  testWidgets('INT-04 stock loss during refresh blocks order', (tester) async {
    await mount(tester);
    harness.stock = 0;

    await submit(tester);

    expect(harness.eligibilityCalls, 0);
    expect(harness.requests, isEmpty);
    expectNoNavigation();

    await finish(tester);
  });

  testWidgets('INT-05 changed session blocks order', (tester) async {
    await mount(tester);
    harness.switchSession = true;

    await submit(tester);

    expect(harness.eligibilityCalls, 1);
    expect(harness.requests, isEmpty);
    expectNoNavigation();

    await finish(tester);
  });

  testWidgets('INT-06 malformed order response blocks navigation',
      (tester) async {
    await mount(tester);
    harness.malformedResponse = true;

    await submit(tester);

    expect(harness.requests, hasLength(1));
    expectNoNavigation();

    await finish(tester);
  });

  testWidgets('INT-07 uncertain retry preserves idempotency key',
      (tester) async {
    await mount(tester);
    harness.responseStatus = 500;

    await submit(tester);

    expect(harness.requests, hasLength(1));
    expectNoNavigation();

    final firstKey = harness.requests.first.headers['x-idempotency-key'];

    expect(firstKey, isNotEmpty);

    harness.responseStatus = 201;

    // Let the previous failure Snackbar expire before retrying.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Lanjut Bayar').hitTestable(), findsOneWidget);

    await submit(tester);

    expect(harness.requests, hasLength(2));
    expect(
      harness.requests.last.headers['x-idempotency-key'],
      firstKey,
    );
    expect(
      harness.requests.last.body,
      harness.requests.first.body,
    );
    expect(find.text('SYNTHETIC_DESTINATION'), findsOneWidget);

    await finish(tester);
  });

  Future<void> startPendingCheckout(WidgetTester tester) async {
    final button = find.text('Lanjut Bayar');

    await tester.ensureVisible(button);
    expect(button.hitTestable(), findsOneWidget);

    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('INT-08 rapid double tap sends one order', (tester) async {
    await mount(tester);
    final gate = Completer<void>();
    harness.eligibilityGate = gate;

    final button = find.text('Lanjut Bayar');
    await tester.ensureVisible(button);
    expect(button.hitTestable(), findsOneWidget);

    final position = tester.getCenter(button);

    try {
      await tester.tapAt(position);
      await tester.tapAt(position);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(harness.eligibilityCalls, 1);
      expect(harness.requests, isEmpty);
    } finally {
      gate.complete();
    }

    await tester.pumpAndSettle();

    expect(harness.requests, hasLength(1));
    expect(find.text('SYNTHETIC_DESTINATION'), findsOneWidget);

    await finish(tester);
  });

  testWidgets('INT-09 cart mutation during eligibility blocks order',
      (tester) async {
    await mount(tester);
    final gate = Completer<void>();
    harness.eligibilityGate = gate;

    try {
      await startPendingCheckout(tester);

      expect(harness.eligibilityCalls, 1);
      expect(harness.requests, isEmpty);

      cart.clear();
    } finally {
      gate.complete();
    }

    await tester.pumpAndSettle();

    expect(harness.requests, isEmpty);
    expectNoNavigation();

    await finish(tester);
  });

  testWidgets('INT-10 refreshed price requires review before order',
      (tester) async {
    await mount(tester);

    harness.price = 20000;

    await submit(tester);

    expect(harness.requests, isEmpty);
    expectNoNavigation();

    await finish(tester);
  });

  testWidgets('INT-11 disposed checkout ignores pending response',
      (tester) async {
    await mount(tester);
    final gate = Completer<void>();
    harness.orderGate = gate;

    try {
      await startPendingCheckout(tester);

      expect(harness.requests, hasLength(1));

      await tester.pumpWidget(const SizedBox.shrink());
    } finally {
      gate.complete();
    }

    await tester.pumpAndSettle();

    expectNoNavigation();
    expect(tester.takeException(), isNull);

    await finish(tester);
  });

  testWidgets('INT-12 account switch ignores previous order response',
      (tester) async {
    await mount(tester);
    final gate = Completer<void>();
    harness.orderGate = gate;

    try {
      await startPendingCheckout(tester);

      expect(harness.requests, hasLength(1));

      harness.token = 'synthetic-session-B';
      harness.state.invalidateSession();
      cart.resetAccountState();

      cart.add(
        const MenuItem(
          productId: productId,
          sku: sku,
          name: 'New Session Coffee',
          category: 'Kopi',
          price: 15000,
          stock: 5,
          colors: [Color(0xFF795548), Color(0xFF000000)],
        ),
      );
    } finally {
      gate.complete();
    }

    await tester.pumpAndSettle();

    expect(harness.requests, hasLength(1));
    expect(
      harness.requests.single.headers['authorization'],
      'Bearer synthetic-session-A',
    );
    expect(
      cart.qty(
        const MenuItem(
          productId: productId,
          sku: sku,
          name: 'New Session Coffee',
          category: 'Kopi',
          price: 15000,
          stock: 5,
          colors: [Color(0xFF795548), Color(0xFF000000)],
        ),
      ),
      1,
    );
    expectNoNavigation();

    await finish(tester);
  });

  testWidgets('INT-13 pending order keeps immutable request body',
      (tester) async {
    await mount(tester);
    final gate = Completer<void>();
    harness.orderGate = gate;

    try {
      await startPendingCheckout(tester);

      expect(harness.requests, hasLength(1));

      final originalBody = harness.requests.single.body;

      cart.clear();

      expect(harness.requests.single.body, originalBody);
      expect(
        (jsonDecode(originalBody) as Map<String, dynamic>)['items'],
        [
          {'productId': productId, 'sku': sku, 'qty': 1},
        ],
      );
    } finally {
      gate.complete();
    }

    await tester.pumpAndSettle();

    expect(harness.requests, hasLength(1));
    expect(tester.takeException(), isNull);

    await finish(tester);
  });

  Future<void> waitForCheckoutMessage(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Lanjut Bayar').hitTestable(), findsOneWidget);
  }

  testWidgets('INT-14 pickup uses pickup channel and payment route',
      (tester) async {
    GerobakState.instance.antarKuy = false;

    await mount(tester);

    expect(GerobakState.instance.antarKuy, isFalse);

    await submit(tester);

    expect(harness.requests, hasLength(1));

    final body =
        jsonDecode(harness.requests.single.body) as Map<String, dynamic>;

    expect(body['channel'], 'PICKUP_OR_DIRECT');
    expect(find.text('SYNTHETIC_PAYMENT_ROUTE'), findsOneWidget);

    await finish(tester);
  });

  testWidgets('INT-15 confirmed refreshed price permits retry', (tester) async {
    await mount(tester);

    final initialCatalogCalls = harness.catalogCalls;

    harness.price = 20000;

    await submit(tester);

    expect(harness.requests, isEmpty);
    expectNoNavigation();
    expect(harness.catalogCalls, greaterThan(initialCatalogCalls));

    expect(cart.items.keys.single.price, 20000);
    expect(cart.items.values.single, 1);

    await waitForCheckoutMessage(tester);

    final callsBeforeRetry = harness.catalogCalls;

    await submit(tester);

    expect(harness.catalogCalls, greaterThan(callsBeforeRetry));
    expect(harness.requests, hasLength(1));
    expect(find.text('SYNTHETIC_DESTINATION'), findsOneWidget);

    await finish(tester);
  });

  testWidgets('INT-16 repeated price changes require new confirmation',
      (tester) async {
    await mount(tester);

    harness.price = 20000;

    await submit(tester);

    expect(harness.requests, isEmpty);
    expect(cart.items.keys.single.price, 20000);
    expectNoNavigation();

    await waitForCheckoutMessage(tester);

    harness.price = 25000;

    await submit(tester);

    expect(harness.requests, isEmpty);
    expect(cart.items.keys.single.price, 25000);
    expect(cart.items.values.single, 1);
    expectNoNavigation();

    await waitForCheckoutMessage(tester);

    await submit(tester);

    expect(harness.requests, hasLength(1));
    expect(find.text('SYNTHETIC_DESTINATION'), findsOneWidget);

    await finish(tester);
  });
}
