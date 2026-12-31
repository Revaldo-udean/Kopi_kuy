import 'dart:async';

// Retain installed Material API until SDK migration is approved.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_kuy/models/cart.dart';
import 'package:kopi_kuy/models/catalog_state.dart';
import 'package:kopi_kuy/models/menu_item.dart';
import 'package:kopi_kuy/screens/order/cart_screen.dart';

const productId = '11111111-1111-4111-8111-111111111111';

class CartHarness {
  DateTime now = DateTime.utc(2026, 12, 31, 5);
  int price = 15000;
  int stock = 5;
  int calls = 0;
  bool fail = false;
  bool removed = false;
  Completer<Object?>? pending;

  late final CatalogState state = CatalogState(
    clock: () => now,
    loader: () async {
      calls++;
      if (fail) throw StateError('Synthetic failure');
      if (pending != null) return pending!.future;
      return payload();
    },
  );

  Map<String, dynamic> payload() => {
        'snapshotAt': now.toIso8601String(),
        'businessDate': '2026-12-31',
        'availabilityScope': 'ELIGIBLE_PUSHCARTS',
        'items': [
          if (!removed)
            {
              'id': productId,
              'sku': 'SYNTHETIC-CART',
              'name': 'Synthetic Cart Coffee',
              'category': 'Kopi',
              'price': price,
              'baseUnit': 'CUP',
              'isActive': true,
              'availableQuantity': stock,
              'isAvailable': stock > 0,
            },
        ],
      };

  MenuItem item() => const MenuItem(
        productId: productId,
        sku: 'SYNTHETIC-CART',
        name: 'Synthetic Cart Coffee',
        category: 'Kopi',
        price: 10000,
        stock: 10,
        colors: [
          Color(0xFF795548),
          Color(0xFF000000),
        ],
      );
}

void main() {
  final cart = Cart.instance;
  late CartHarness harness;

  setUp(() {
    cart.resetAccountState();
    harness = CartHarness();
  });

  tearDown(() {
    cart.resetAccountState();
  });

  Future<void> mount(
    WidgetTester tester, {
    int quantity = 1,
    bool settle = true,
  }) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    for (var i = 0; i < quantity; i++) {
      cart.add(harness.item());
    }

    await tester.pumpWidget(
      MaterialApp(
        home: CartScreen(catalogState: harness.state),
      ),
    );

    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    harness.state.dispose();
    expect(tester.takeException(), isNull);
  }

  Finder checkoutButton(String label) => find
      .ancestor(
        of: find.text(label),
        matching: find.byType(GestureDetector),
      )
      .first;

  void expectBlocked() {
    expect(find.text('Pesanan belum siap'), findsOneWidget);
    expect(find.text('Lanjut Bayar'), findsNothing);
  }

  void expectReady() {
    expect(find.text('Lanjut Bayar'), findsOneWidget);
    expect(find.text('Pesanan belum siap'), findsNothing);
  }

  Future<void> refresh(WidgetTester tester) async {
    harness.now = harness.now.add(const Duration(seconds: 1));
    await harness.state.refresh();
    await tester.pumpAndSettle();
  }

  testWidgets('CART-UI-01 authoritative price and subtotal', (tester) async {
    await mount(tester, quantity: 2);

    expect(cart.count, 2);
    expect(cart.total, 30000);
    expect(find.text('Synthetic Cart Coffee'), findsOneWidget);
    expect(find.text('${rupiah(15000)} · Sisa 5'), findsOneWidget);
    expect(find.text(rupiah(30000)), findsNWidgets(2));
    expectReady();

    await finish(tester);
  });

  testWidgets('CART-UI-02 displays changed price', (tester) async {
    await mount(tester);

    expect(
      find.text('Harga berubah: ${rupiah(10000)} → ${rupiah(15000)}'),
      findsOneWidget,
    );

    await finish(tester);
  });

  testWidgets('CART-UI-03 stock drop preserves quantity', (tester) async {
    harness.stock = 1;
    await mount(tester, quantity: 3);

    expect(cart.count, 3);
    expect(find.text('Stok tidak mencukupi'), findsOneWidget);
    expectBlocked();

    await finish(tester);
  });

  testWidgets('CART-UI-04 sold-out product blocks checkout', (tester) async {
    harness.stock = 0;
    await mount(tester);

    expect(cart.count, 1);
    expect(find.text('Produk tidak tersedia'), findsOneWidget);
    expectBlocked();

    await finish(tester);
  });

  testWidgets('CART-UI-05 removed product remains visible', (tester) async {
    harness.removed = true;
    await mount(tester);

    expect(cart.count, 1);
    expect(find.text('Synthetic Cart Coffee'), findsOneWidget);
    expect(find.text('Produk tidak tersedia'), findsOneWidget);
    expectBlocked();

    await finish(tester);
  });

  testWidgets('CART-UI-06 quantity increase respects stock', (tester) async {
    harness.stock = 2;
    await mount(tester);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(cart.count, 2);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(cart.count, 2);
    expectReady();

    await finish(tester);
  });

  testWidgets('CART-UI-07 reducing quantity restores checkout', (tester) async {
    harness.stock = 1;
    await mount(tester, quantity: 2);

    expectBlocked();

    await tester.tap(find.byIcon(Icons.remove));
    await tester.pumpAndSettle();

    expect(cart.count, 1);
    expectReady();

    await finish(tester);
  });

  testWidgets('CART-UI-08 loading blocks checkout', (tester) async {
    harness.pending = Completer<Object?>();
    await mount(tester, settle: false);

    expect(find.text('Memuat katalog...'), findsOneWidget);
    expectBlocked();

    harness.pending!.complete(harness.payload());
    harness.pending = null;
    await tester.pumpAndSettle();

    expectReady();
    await finish(tester);
  });

  testWidgets('CART-UI-09 refresh blocks old snapshot', (tester) async {
    await mount(tester);
    expectReady();

    harness.pending = Completer<Object?>();
    final request = harness.state.refresh();
    await tester.pump();

    expectBlocked();

    harness.pending!.complete(harness.payload());
    harness.pending = null;
    await request;
    await tester.pumpAndSettle();

    expectReady();
    await finish(tester);
  });

  testWidgets('CART-UI-10 network failure blocks checkout', (tester) async {
    harness.fail = true;
    await mount(tester);

    expect(find.text('Katalog gagal dimuat'), findsOneWidget);
    expectBlocked();

    final button = tester.widget<GestureDetector>(
      checkoutButton('Pesanan belum siap'),
    );
    expect(button.onTap, isNull);

    await finish(tester);
  });

  testWidgets('CART-UI-11 retry restores checkout', (tester) async {
    harness.fail = true;
    await mount(tester);
    expectBlocked();

    harness.fail = false;

    await tester.tap(find.text('Muat ulang'));
    await tester.pumpAndSettle();

    expect(harness.calls, 2);
    expectReady();

    await finish(tester);
  });

  testWidgets('CART-UI-12 stale catalog blocks checkout', (tester) async {
    await mount(tester);
    expectReady();

    harness.now = harness.now.add(const Duration(seconds: 61));
    await tester.pump(const Duration(seconds: 61));
    await tester.pumpAndSettle();

    expect(harness.state.status, CatalogStatus.stale);
    expectBlocked();

    await finish(tester);
  });

  testWidgets('CART-UI-13 session invalidation blocks checkout',
      (tester) async {
    await mount(tester);
    expectReady();

    harness.state.invalidateSession();
    await tester.pumpAndSettle();

    expectBlocked();

    await finish(tester);
  });

  testWidgets('CART-UI-14 stock recovery restores checkout', (tester) async {
    harness.stock = 0;
    await mount(tester);
    expectBlocked();

    harness.stock = 5;
    await refresh(tester);

    expect(cart.count, 1);
    expectReady();

    await finish(tester);
  });

  testWidgets('CART-UI-15 refresh updates price and subtotal', (tester) async {
    await mount(tester, quantity: 2);

    harness.price = 21000;
    await refresh(tester);

    expect(cart.count, 2);
    expect(cart.total, 42000);
    expect(find.text(rupiah(42000)), findsNWidgets(2));
    expectReady();

    await finish(tester);
  });

  testWidgets('CART-UI-16 empty cart blocks checkout', (tester) async {
    await mount(tester, quantity: 0);

    expect(cart.isEmpty, isTrue);
    expect(find.text('Keranjang masih kosong.'), findsOneWidget);
    expectBlocked();

    await finish(tester);
  });
}
