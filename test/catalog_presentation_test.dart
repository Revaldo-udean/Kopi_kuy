import 'dart:async';

// Retain the installed Material API until SDK migration is approved.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_kuy/models/cart.dart';
import 'package:kopi_kuy/models/catalog_snapshot.dart';
import 'package:kopi_kuy/models/catalog_state.dart';
import 'package:kopi_kuy/models/menu_item.dart';
import 'package:kopi_kuy/screens/home/home_screen.dart';
import 'package:kopi_kuy/screens/menu/menu_gerobak_screen.dart';
import 'package:kopi_kuy/widgets/catalog_presentation.dart';

const productA = '11111111-1111-4111-8111-111111111111';
const productB = '22222222-2222-4222-8222-222222222222';

final initialTime = DateTime.utc(2026, 12, 31, 5);

Map<String, dynamic> product({
  String id = productA,
  String sku = 'SYNTHETIC-A',
  String name = 'Synthetic Coffee',
  String category = 'Synthetic Category',
  int price = 23000,
  int stock = 3,
}) =>
    {
      'id': id,
      'sku': sku,
      'name': name,
      'category': category,
      'price': price,
      'baseUnit': 'CUP',
      'isActive': true,
      'availableQuantity': stock,
      'isAvailable': stock > 0,
    };

Map<String, dynamic> snapshot(
  List<Map<String, dynamic>> items, {
  DateTime? timestamp,
}) =>
    {
      'snapshotAt': (timestamp ?? initialTime).toIso8601String(),
      'businessDate': '2026-12-31',
      'availabilityScope': 'ELIGIBLE_PUSHCARTS',
      'items': items,
    };

class CatalogHarness {
  DateTime now = initialTime;
  late Object? response;
  bool fail = false;
  int calls = 0;
  Completer<Object?>? pending;

  late final CatalogState state = CatalogState(
    clock: () => now,
    loader: () async {
      calls++;
      if (fail) throw StateError('Synthetic network failure');
      final request = pending;
      if (request != null) return request.future;
      return response;
    },
  );

  CatalogHarness() {
    response = snapshot([product()]);
  }

  void dispose() {
    state.dispose();
  }
}

Future<void> mountStatus(
  WidgetTester tester,
  CatalogState state,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ListenableBuilder(
          listenable: state,
          builder: (_, __) => CatalogStatusPanel(state: state),
        ),
      ),
    ),
  );
}

void main() {
  late CatalogHarness harness;

  setUp(() {
    Cart.instance.resetAccountState();
    harness = CatalogHarness();
  });

  tearDown(() {
    harness.dispose();
    Cart.instance.resetAccountState();
  });

  test('UI-01 adapter preserves authoritative identity', () {
    final item = catalogMenuItem(
      CatalogProduct.fromJson(product()),
    );

    expect(item.productId, productA);
    expect(item.effectiveSku, 'SYNTHETIC-A');
    expect(item.name, 'Synthetic Coffee');
    expect(item.category, 'Synthetic Category');
  });

  test('UI-02 adapter preserves backend price and stock', () {
    final item = catalogMenuItem(
      CatalogProduct.fromJson(
        product(price: 98765, stock: 19),
      ),
    );

    expect(item.price, 98765);
    expect(item.stock, 19);
  });

  test('UI-03 unknown SKU does not substitute dummy products', () {
    final item = catalogMenuItem(
      CatalogProduct.fromJson(
        product(sku: 'UNKNOWN-TEST-SKU'),
      ),
    );

    expect(item.effectiveSku, 'UNKNOWN-TEST-SKU');
    expect(item.image, isNull);
    expect(item.name, 'Synthetic Coffee');
    expect(item.price, 23000);
    expect(item.stock, 3);
  });

  test('UI-04 sold-out products remain visible', () async {
    harness.response = snapshot([
      product(stock: 0),
      product(
        id: productB,
        sku: 'SYNTHETIC-B',
        name: 'Available Product',
      ),
    ]);

    await harness.state.refresh();

    final items = catalogMenuItems(harness.state);

    expect(items, hasLength(2));
    expect(items.first.soldOut, isTrue);
    expect(items.first.stock, 0);
    expect(items.last.soldOut, isFalse);
  });

  test('UI-05 sold-out add is rejected', () async {
    harness.response = snapshot([product(stock: 0)]);
    await harness.state.refresh();

    final item = catalogMenuItems(harness.state).single;

    expect(addCurrentCatalogProduct(harness.state, item), isFalse);
    expect(Cart.instance.isEmpty, isTrue);
  });

  test('UI-06 add respects available quantity', () async {
    harness.response = snapshot([product(stock: 2)]);
    await harness.state.refresh();

    final item = catalogMenuItems(harness.state).single;

    expect(addCurrentCatalogProduct(harness.state, item), isTrue);
    expect(addCurrentCatalogProduct(harness.state, item), isTrue);
    expect(addCurrentCatalogProduct(harness.state, item), isFalse);
    expect(Cart.instance.qty(item), 2);
  });

  test('UI-07 add resolves latest price and stock', () async {
    await harness.state.refresh();

    final old = catalogMenuItems(harness.state).single;

    expect(addCurrentCatalogProduct(harness.state, old), isTrue);

    harness.now = initialTime.add(const Duration(seconds: 1));
    harness.response = snapshot(
      [product(price: 31000, stock: 2)],
      timestamp: harness.now,
    );

    await harness.state.refresh();

    expect(addCurrentCatalogProduct(harness.state, old), isTrue);
    expect(Cart.instance.items.keys.single.price, 31000);
    expect(Cart.instance.items.keys.single.stock, 2);
    expect(Cart.instance.count, 2);
    expect(Cart.instance.total, 62000);
    expect(addCurrentCatalogProduct(harness.state, old), isFalse);
  });

  test('UI-08 removed product cannot be added', () async {
    await harness.state.refresh();

    final old = catalogMenuItems(harness.state).single;

    harness.now = initialTime.add(const Duration(seconds: 1));
    harness.response = snapshot(
      [
        product(
          id: productB,
          sku: 'SYNTHETIC-B',
        ),
      ],
      timestamp: harness.now,
    );

    await harness.state.refresh();

    expect(addCurrentCatalogProduct(harness.state, old), isFalse);
    expect(Cart.instance.isEmpty, isTrue);
  });

  test('UI-09 conflicting SKU is rejected', () async {
    await harness.state.refresh();

    final conflicting = catalogMenuItem(
      CatalogProduct.fromJson(
        product(sku: 'CONFLICTING-SKU'),
      ),
    );

    expect(
      addCurrentCatalogProduct(harness.state, conflicting),
      isFalse,
    );
    expect(Cart.instance.isEmpty, isTrue);
  });

  testWidgets('UI-10 idle status is visible', (tester) async {
    await mountStatus(tester, harness.state);

    expect(find.text('Katalog belum dimuat'), findsOneWidget);
    expect(catalogMenuItems(harness.state), isEmpty);
    expect(find.text('Muat ulang'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('UI-11 loading blocks catalog display', (tester) async {
    harness.pending = Completer<Object?>();

    final refresh = harness.state.refresh();

    await mountStatus(tester, harness.state);

    expect(find.text('Memuat katalog...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(catalogMenuItems(harness.state), isEmpty);

    harness.pending!.complete(snapshot([product()]));
    await refresh;
    await tester.pump();

    expect(catalogMenuItems(harness.state), hasLength(1));

    await tester.pumpWidget(const SizedBox.shrink());
    harness.dispose();
    harness = CatalogHarness();
  });

  testWidgets('UI-12 empty catalog has explicit status', (tester) async {
    harness.response = snapshot([]);
    await harness.state.refresh();

    await mountStatus(tester, harness.state);

    expect(find.text('Belum ada produk tersedia'), findsOneWidget);
    expect(catalogMenuItems(harness.state), isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
    harness.dispose();
    harness = CatalogHarness();
  });

  testWidgets('UI-13 error supports retry', (tester) async {
    harness.fail = true;
    await harness.state.refresh();

    await mountStatus(tester, harness.state);

    expect(find.text('Katalog gagal dimuat'), findsOneWidget);
    expect(catalogMenuItems(harness.state), isEmpty);

    harness.fail = false;

    await tester.tap(find.text('Muat ulang'));
    await tester.pumpAndSettle();

    expect(harness.calls, 2);
    expect(harness.state.status, CatalogStatus.ready);
    expect(catalogMenuItems(harness.state), hasLength(1));

    await tester.pumpWidget(const SizedBox.shrink());
    harness.dispose();
    harness = CatalogHarness();
  });

  testWidgets('UI-14 refreshing blocks old products', (tester) async {
    await harness.state.refresh();

    final old = catalogMenuItems(harness.state).single;

    harness.pending = Completer<Object?>();
    final refresh = harness.state.refresh();

    await mountStatus(tester, harness.state);

    expect(find.text('Memperbarui katalog...'), findsOneWidget);
    expect(catalogMenuItems(harness.state), isEmpty);
    expect(addCurrentCatalogProduct(harness.state, old), isFalse);

    harness.pending!.complete(snapshot([product()]));
    await refresh;
    await tester.pump();

    await tester.pumpWidget(const SizedBox.shrink());
    harness.dispose();
    harness = CatalogHarness();
  });

  test('UI-15 stale catalog rejects add', () async {
    await harness.state.refresh();

    final old = catalogMenuItems(harness.state).single;

    harness.now = initialTime.add(const Duration(minutes: 5));

    expect(catalogReady(harness.state), isFalse);
    expect(catalogMenuItems(harness.state), isEmpty);
    expect(addCurrentCatalogProduct(harness.state, old), isFalse);
    expect(Cart.instance.isEmpty, isTrue);
  });

  test('UI-16 session invalidation rejects previous products', () async {
    await harness.state.refresh();

    final old = catalogMenuItems(harness.state).single;

    harness.state.invalidateSession();

    expect(catalogMenuItems(harness.state), isEmpty);
    expect(addCurrentCatalogProduct(harness.state, old), isFalse);
    expect(Cart.instance.isEmpty, isTrue);
  });

  testWidgets('UI-17 menu renders dynamic categories and products',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1400));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    harness.response = snapshot([
      product(),
      product(
        id: productB,
        sku: 'SYNTHETIC-B',
        name: 'Synthetic Tea',
        category: 'Synthetic Tea Category',
        stock: 0,
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: MenuGerobakScreen(catalogState: harness.state),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Synthetic Coffee'), findsOneWidget);
    expect(find.text('Synthetic Tea'), findsOneWidget);
    expect(find.text('Synthetic Category'), findsNWidgets(2));
    expect(find.text('Synthetic Tea Category'), findsNWidgets(2));
    expect(find.text('Habis'), findsWidgets);
    expect(harness.calls, greaterThanOrEqualTo(1));

    await tester.tap(find.text('Synthetic Tea Category').first);
    await tester.pumpAndSettle();

    expect(find.text('Synthetic Coffee'), findsNothing);
    expect(find.text('Synthetic Tea'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    harness.dispose();
    harness = CatalogHarness();
  });

  testWidgets('UI-18 Home renders backend products without dummy list',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    harness.response = snapshot([
      product(
        name: 'Synthetic Home Product',
        price: 87654,
        stock: 7,
      ),
    ]);

    await harness.state.refresh();

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(catalogState: harness.state),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Synthetic Home Product'), findsOneWidget);
    expect(find.text('Sisa 7'), findsOneWidget);
    expect(find.text(rupiah(87654)), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    harness.dispose();
    harness = CatalogHarness();
  });
}
