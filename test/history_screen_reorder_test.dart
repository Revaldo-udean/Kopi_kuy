import 'dart:async';

// Retain the existing Material API until an approved SDK migration.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_kuy/core/routes/app_routes.dart';
import 'package:kopi_kuy/models/cart.dart';
import 'package:kopi_kuy/models/catalog_state.dart';
import 'package:kopi_kuy/models/menu_item.dart';
import 'package:kopi_kuy/screens/history/history_screen.dart';

const productId = '11111111-1111-4111-8111-111111111111';
const orderCode = 'SYNTHETIC-ORDER-01';
const cartDestination = 'Synthetic Cart Destination';

class Harness {
  Harness() {
    catalog = CatalogState(
      loader: loadCatalog,
      clock: () => now,
    );
  }

  final cart = Cart.instance;
  final now = DateTime.utc(2026, 12, 31, 6);
  late final CatalogState catalog;

  String? token = 'synthetic-session-A';
  String channel = 'ANTAR_KUY';

  bool malformedHistory = false;
  bool failHistory = false;
  bool failCatalog = false;

  int stock = 8;
  int price = 23000;
  int historyCalls = 0;
  int catalogCalls = 0;

  Completer<void>? catalogGate;
  Completer<void>? historyGate;

  Future<String?> readToken() async => token;

  Future<Map<String, dynamic>> loadHistory(String session) async {
    historyCalls++;

    await historyGate?.future;

    if (failHistory) {
      throw StateError('Synthetic history failure');
    }

    return {
      'orders': [
        {
          'id': '22222222-2222-4222-8222-222222222222',
          'orderNumber': orderCode,
          'channel': channel,
          'status': 'COMPLETED',
          'pointName': 'Synthetic point',
          'totalAmount': 30000,
          'createdAt': now.toIso8601String(),
          'items': [
            {
              'productId': malformedHistory ? 'invalid' : productId,
              'sku': 'COFFEE',
              'name': 'Synthetic Coffee',
              'qty': 2,
              'unitPrice': 15000,
              'lineTotal': 30000,
            },
          ],
        },
      ],
    };
  }

  Future<Object?> loadCatalog() async {
    catalogCalls++;

    await catalogGate?.future;

    if (failCatalog) {
      throw StateError('Synthetic catalog failure');
    }

    return {
      'snapshotAt': now.toIso8601String(),
      'businessDate': '2026-12-31',
      'availabilityScope': 'ELIGIBLE_PUSHCARTS',
      'items': [
        {
          'id': productId,
          'sku': 'COFFEE',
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
  }

  Finder button([String code = orderCode]) =>
      find.byKey(ValueKey('history-reorder-$code'));

  Future<void> mount(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));

    await tester.pumpWidget(
      MaterialApp(
        home: HistoryScreen(
          catalogState: catalog,
          readHistoryToken: readToken,
          loadHistory: loadHistory,
        ),
        routes: {
          AppRoutes.cart: (_) => const Scaffold(
                body: Text(cartDestination),
              ),
        },
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();
  }

  Future<void> tapReorder(WidgetTester tester) async {
    await tester.ensureVisible(button());
    await tester.tap(button());
    await tester.pump();
  }

  bool enabled(WidgetTester tester, [String code = orderCode]) =>
      tester.widget<GestureDetector>(button(code)).onTap != null;

  void seedCart() {
    cart.add(menuItems.firstWhere((item) => !item.soldOut));
  }

  Future<void> cleanup(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());

    if (catalogGate != null && !catalogGate!.isCompleted) {
      catalogGate!.complete();
    }

    if (historyGate != null && !historyGate!.isCompleted) {
      historyGate!.complete();
    }

    await tester.pump();
    catalog.dispose();
    cart.resetAccountState();

    await tester.binding.setSurfaceSize(null);
  }
}

void main() {
  late Harness h;

  setUp(() {
    Cart.instance.resetAccountState();
    h = Harness();
  });

  void scenario(
    String name,
    Future<void> Function(WidgetTester tester) run,
  ) {
    testWidgets(name, (tester) async {
      try {
        await run(tester);
      } finally {
        await h.cleanup(tester);
      }
    });
  }

  scenario('HW-01 authoritative history is displayed once', (tester) async {
    await h.mount(tester);

    expect(find.text(orderCode), findsOneWidget);
    expect(h.button(), findsOneWidget);
    expect(h.enabled(tester), isTrue);
    expect(h.historyCalls, 1);
    expect(h.catalogCalls, 0);
  });

  scenario('HW-02 valid reorder opens cart destination', (tester) async {
    await h.mount(tester);
    await h.tapReorder(tester);
    await tester.pumpAndSettle();

    expect(find.text(cartDestination), findsOneWidget);
    expect(h.cart.count, 2);
    expect(h.catalogCalls, 1);
  });

  scenario('HW-03 latest price and exact quantity are used', (tester) async {
    h.seedCart();
    await h.mount(tester);
    await h.tapReorder(tester);
    await tester.pumpAndSettle();

    expect(h.cart.items.length, 1);
    expect(h.cart.items.keys.single.productId, productId);
    expect(h.cart.items.keys.single.price, 23000);
    expect(h.cart.count, 2);
    expect(h.cart.total, 46000);
  });

  scenario('HW-04 dummy history cannot reorder', (tester) async {
    h.token = null;

    await h.mount(tester);

    final dummy = h.button('KK-0291');

    expect(dummy, findsOneWidget);
    expect(h.enabled(tester, 'KK-0291'), isFalse);

    await tester.ensureVisible(dummy);
    await tester.tap(dummy);
    await tester.pumpAndSettle();

    expect(h.catalogCalls, 0);
    expect(h.cart.isEmpty, isTrue);
    expect(find.text(cartDestination), findsNothing);
  });

  scenario('HW-05 malformed structured history disables reorder',
      (tester) async {
    h.malformedHistory = true;

    await h.mount(tester);

    expect(h.button(), findsOneWidget);
    expect(h.enabled(tester), isFalse);

    await h.tapReorder(tester);

    expect(h.catalogCalls, 0);
    expect(h.cart.isEmpty, isTrue);
  });

  scenario('HW-06 group order reorder is disabled', (tester) async {
    h.channel = 'KUY_BARENG';

    await h.mount(tester);

    expect(h.button(), findsOneWidget);
    expect(h.enabled(tester), isFalse);

    await h.tapReorder(tester);

    expect(h.catalogCalls, 0);
    expect(h.cart.isEmpty, isTrue);
  });

  scenario('HW-07 sold-out product blocks navigation', (tester) async {
    h.stock = 0;

    await h.mount(tester);
    await h.tapReorder(tester);
    await tester.pumpAndSettle();

    expect(find.text(cartDestination), findsNothing);
    expect(h.cart.isEmpty, isTrue);
    expect(
      find.text('Produk dalam pesanan ini sudah tidak tersedia.'),
      findsOneWidget,
    );
  });

  scenario('HW-08 insufficient stock blocks navigation', (tester) async {
    h.stock = 1;

    await h.mount(tester);
    await h.tapReorder(tester);
    await tester.pumpAndSettle();

    expect(find.text(cartDestination), findsNothing);
    expect(h.cart.isEmpty, isTrue);
    expect(
      find.text('Stok tidak mencukupi untuk pesanan ini.'),
      findsOneWidget,
    );
  });

  scenario('HW-09 catalog failure preserves previous cart', (tester) async {
    h.seedCart();
    h.failCatalog = true;

    final before = Map<MenuItem, int>.of(h.cart.items);

    await h.mount(tester);
    await h.tapReorder(tester);
    await tester.pumpAndSettle();

    expect(h.cart.items, before);
    expect(find.text(cartDestination), findsNothing);
    expect(
      find.text('Katalog belum tersedia. Silakan coba lagi.'),
      findsOneWidget,
    );
  });

  scenario('HW-10 session switch aborts pending reorder', (tester) async {
    h.catalogGate = Completer<void>();

    await h.mount(tester);
    await h.tapReorder(tester);

    expect(h.catalogCalls, 1);

    h.token = 'synthetic-session-B';
    h.catalogGate!.complete();

    await tester.pumpAndSettle();

    expect(h.cart.isEmpty, isTrue);
    expect(find.text(cartDestination), findsNothing);
    expect(
      find.text('Sesi berubah. Silakan buka kembali riwayat pesanan.'),
      findsOneWidget,
    );
  });

  scenario('HW-11 repeated tap cannot start another reorder', (tester) async {
    h.catalogGate = Completer<void>();

    await h.mount(tester);
    await h.tapReorder(tester);

    expect(h.enabled(tester), isFalse);

    await tester.tap(h.button());
    await tester.pump();

    expect(h.catalogCalls, 1);

    h.catalogGate!.complete();
    await tester.pumpAndSettle();

    expect(find.text(cartDestination), findsOneWidget);
    expect(h.cart.count, 2);
    expect(h.catalogCalls, 1);
  });

  scenario('HW-12 dispose during pending reorder is safe', (tester) async {
    h.catalogGate = Completer<void>();

    await h.mount(tester);
    await h.tapReorder(tester);

    await tester.pumpWidget(const SizedBox.shrink());

    h.catalogGate!.complete();

    await tester.pumpAndSettle();

    expect(h.cart.isEmpty, isTrue);
    expect(tester.takeException(), isNull);
  });

  scenario('HW-13 history response from old session is discarded',
      (tester) async {
    h.historyGate = Completer<void>();

    await h.mount(tester);

    expect(h.historyCalls, 1);
    expect(find.text(orderCode), findsNothing);

    h.token = 'synthetic-session-B';
    h.historyGate!.complete();

    await tester.pumpAndSettle();

    expect(find.text(orderCode), findsNothing);
    expect(h.button(), findsNothing);
    expect(h.cart.isEmpty, isTrue);
    expect(h.catalogCalls, 0);
  });

  scenario('HW-14 history request failure has no dummy fallback',
      (tester) async {
    h.failHistory = true;

    await h.mount(tester);

    expect(find.text(orderCode), findsNothing);
    expect(find.text('KK-0291'), findsNothing);
    expect(find.text('Pesan Lagi'), findsNothing);
    expect(h.cart.isEmpty, isTrue);
    expect(h.catalogCalls, 0);
  });
}
