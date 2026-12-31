import 'package:flutter_test/flutter_test.dart';

import 'package:kopi_kuy/models/catalog_snapshot.dart';

const productId = '123e4567-e89b-12d3-a456-426614174000';
const secondId = '123e4567-e89b-12d3-a456-426614174001';

Map<String, dynamic> product([
  Map<String, dynamic> overrides = const {},
]) {
  return {
    'id': productId,
    'sku': 'DEMO-AMERICANO',
    'name': 'Americano',
    'category': 'COFFEE',
    'price': 15000,
    'baseUnit': 'CUP',
    'isActive': true,
    'availableQuantity': 10,
    'isAvailable': true,
    ...overrides,
  };
}

Map<String, dynamic> catalog([
  Map<String, dynamic> overrides = const {},
]) {
  return {
    'snapshotAt': '2026-12-30T17:00:00.000Z',
    'businessDate': '2026-12-31',
    'availabilityScope': 'ELIGIBLE_PUSHCARTS',
    'items': [product()],
    ...overrides,
  };
}

void main() {
  group('CAT-V1 catalog snapshot', () {
    test('accepts a valid catalog response', () {
      final result = CatalogSnapshot.fromJson(catalog());

      expect(result.items.length, 1);
      expect(result.items.single.id, productId);
      expect(result.items.single.price, 15000);
      expect(result.items.single.availableQuantity, 10);
      expect(result.items.single.isAvailable, isTrue);
      expect(result.businessDate, '2026-12-31');
      expect(result.snapshotAt.isUtc, isTrue);
    });

    test('accepts an empty catalog', () {
      final result = CatalogSnapshot.fromJson(
        catalog({'items': []}),
      );

      expect(result.items, isEmpty);
      expect(result.byId, isEmpty);
      expect(result.bySku, isEmpty);
    });

    test('preserves a sold-out product', () {
      final result = CatalogSnapshot.fromJson(
        catalog({
          'items': [
            product({
              'availableQuantity': 0,
              'isAvailable': false,
            }),
          ],
        }),
      );

      expect(result.items.length, 1);
      expect(result.items.single.availableQuantity, 0);
      expect(result.items.single.isAvailable, isFalse);
    });

    test('uses UUID as canonical identity', () {
      final result = CatalogSnapshot.fromJson(
        catalog({
          'items': [
            product({'id': productId.toUpperCase()}),
          ],
        }),
      );

      expect(result.items.single.id, productId);
      expect(result.byId[productId], isNotNull);
    });

    test('resolves matching UUID and SKU', () {
      final result = CatalogSnapshot.fromJson(catalog());

      expect(
        result.resolveProduct(
          id: productId,
          sku: 'DEMO-AMERICANO',
        ),
        same(result.items.single),
      );
    });

    test('rejects conflicting UUID and SKU resolution', () {
      final result = CatalogSnapshot.fromJson(catalog());

      expect(
        result.resolveProduct(
          id: productId,
          sku: 'WRONG-SKU',
        ),
        isNull,
      );
    });

    test('rejects unknown UUID resolution', () {
      final result = CatalogSnapshot.fromJson(catalog());

      expect(
        result.resolveProduct(
          id: secondId,
          sku: 'DEMO-AMERICANO',
        ),
        isNull,
      );
    });

    test('keeps identity stable across price changes', () {
      final before = CatalogSnapshot.fromJson(catalog());

      final after = CatalogSnapshot.fromJson(
        catalog({
          'items': [
            product({'price': 17000})
          ],
        }),
      );

      expect(
        before.items.single.id,
        after.items.single.id,
      );

      expect(after.items.single.price, 17000);
    });

    test('catalog collections are immutable', () {
      final result = CatalogSnapshot.fromJson(catalog());

      expect(
        () => result.items.clear(),
        throwsUnsupportedError,
      );

      expect(
        () => result.byId.clear(),
        throwsUnsupportedError,
      );

      expect(
        () => result.bySku.clear(),
        throwsUnsupportedError,
      );
    });

    test('rejects duplicate UUID', () {
      expect(
        () => CatalogSnapshot.fromJson(
          catalog({
            'items': [
              product(),
              product({'sku': 'SECOND-SKU'}),
            ],
          }),
        ),
        throwsFormatException,
      );
    });

    test('rejects duplicate SKU', () {
      expect(
        () => CatalogSnapshot.fromJson(
          catalog({
            'items': [
              product(),
              product({'id': secondId}),
            ],
          }),
        ),
        throwsFormatException,
      );
    });

    test('rejects case-variant duplicate UUID', () {
      expect(
        () => CatalogSnapshot.fromJson(
          catalog({
            'items': [
              product(),
              product({
                'id': productId.toUpperCase(),
                'sku': 'SECOND-SKU',
              }),
            ],
          }),
        ),
        throwsFormatException,
      );
    });

    test('accepts the date immediately before WIB midnight', () {
      final result = CatalogSnapshot.fromJson(
        catalog({
          'snapshotAt': '2026-12-30T16:59:59.999Z',
          'businessDate': '2026-12-30',
        }),
      );

      expect(result.businessDate, '2026-12-30');
    });

    test('accepts the WIB new year boundary', () {
      final result = CatalogSnapshot.fromJson(
        catalog({
          'snapshotAt': '2026-12-31T17:00:00.000Z',
          'businessDate': '2027-01-01',
        }),
      );

      expect(result.businessDate, '2027-01-01');
    });

    final invalidMetadata = <Map<String, dynamic>>[
      {'snapshotAt': null},
      {'snapshotAt': 'invalid'},
      {'snapshotAt': '2026-02-30T17:00:00Z'},
      {'snapshotAt': '2026-12-30T24:00:00Z'},
      {'snapshotAt': '2026-12-30T17:60:00Z'},
      {'snapshotAt': '2026-12-31T00:00:00+07:00'},
      {'businessDate': null},
      {'businessDate': '2026-02-30'},
      {'businessDate': '2026-12-30'},
      {'availabilityScope': 'ALL_LOCATIONS'},
      {'availabilityScope': null},
      {'items': null},
      {'items': {}},
      {
        'items': ['invalid']
      },
    ];

    for (var i = 0; i < invalidMetadata.length; i++) {
      test('rejects invalid metadata case $i', () {
        expect(
          () => CatalogSnapshot.fromJson(
            catalog(invalidMetadata[i]),
          ),
          throwsFormatException,
        );
      });
    }

    final invalidProducts = <Map<String, dynamic>>[
      {'id': 'invalid'},
      {'id': null},
      {'sku': ''},
      {'sku': ' DEMO-AMERICANO'},
      {'sku': null},
      {'name': ''},
      {'category': null},
      {'baseUnit': ''},
      {'price': -1},
      {'price': 1.5},
      {'price': '15000'},
      {'price': null},
      {'availableQuantity': -1},
      {'availableQuantity': 1.5},
      {'availableQuantity': '10'},
      {'availableQuantity': null},
      {'availableQuantity': 9007199254740992},
      {'availableQuantity': 0, 'isAvailable': true},
      {'availableQuantity': 10, 'isAvailable': false},
      {'isAvailable': 'true'},
      {'isAvailable': null},
      {'isActive': false},
      {'isActive': 'true'},
    ];

    for (var i = 0; i < invalidProducts.length; i++) {
      test('rejects invalid product case $i', () {
        expect(
          () => CatalogSnapshot.fromJson(
            catalog({
              'items': [product(invalidProducts[i])],
            }),
          ),
          throwsFormatException,
        );
      });
    }

    test('rejects the legacy menu response without CAT-V1 metadata', () {
      expect(
        () => CatalogSnapshot.fromJson({
          'items': [product()],
        }),
        throwsFormatException,
      );
    });

    test('rejects missing availability fields', () {
      final legacy = product()
        ..remove('availableQuantity')
        ..remove('isAvailable');

      expect(
        () => CatalogSnapshot.fromJson(
          catalog({
            'items': [legacy]
          }),
        ),
        throwsFormatException,
      );
    });

    test('rejects a nonobject catalog response', () {
      expect(
        () => CatalogSnapshot.fromJson([]),
        throwsFormatException,
      );
    });
  });
}
