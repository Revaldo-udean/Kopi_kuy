import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:kopi_kuy/core/services/api_client.dart';
import 'package:kopi_kuy/services/catalog_service.dart';

const productId = '00000000-0000-4000-8000-000000000001';
const cartId = '00000000-0000-4000-8000-000000000002';
const timestamp = '2026-12-31T04:00:00.000Z';

Map<String, dynamic> product() => {
      'id': productId,
      'sku': 'COFFEE',
      'name': 'Coffee',
      'category': 'Kopi',
      'price': 15000,
      'baseUnit': 'cup',
      'isActive': true,
      'availableQuantity': 7,
      'isAvailable': true,
    };

Map<String, dynamic> catalog() => {
      'snapshotAt': timestamp,
      'businessDate': '2026-12-31',
      'availabilityScope': 'ELIGIBLE_PUSHCARTS',
      'items': [product()],
    };

Map<String, dynamic> eligibility() => {
      'snapshotAt': timestamp,
      'eligiblePushcarts': [
        {'id': cartId, 'code': '503'},
      ],
    };

http.Response response(Object? body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

void main() {
  late ApiClient api;

  CatalogService service(
    Future<http.Response> Function(http.Request) handler,
  ) {
    api = ApiClient(client: MockClient(handler));
    return CatalogService(api);
  }

  tearDown(() => api.close());

  test('GET menu parses authoritative catalog', () async {
    final svc = service((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, endsWith('/menu'));
      expect(request.headers['authorization'], isNull);
      return response(catalog());
    });

    final result = await svc.fetchCatalog();

    expect(result.items.single.id, productId);
    expect(result.items.single.price, 15000);
    expect(result.items.single.availableQuantity, 7);
  });

  test('zero stock remains visible', () async {
    final svc = service((_) async {
      final item = product()
        ..['availableQuantity'] = 0
        ..['isAvailable'] = false;

      return response(catalog()..['items'] = [item]);
    });

    final result = await svc.fetchCatalog();

    expect(result.items.length, 1);
    expect(result.items.single.isAvailable, isFalse);
  });

  test('empty catalog does not use dummy products', () async {
    final svc = service((_) async => response(catalog()..['items'] = []));

    expect((await svc.fetchCatalog()).items, isEmpty);
  });

  test('legacy catalog fails closed', () async {
    final svc = service((_) async => response({
          'items': [product()]
        }));

    await expectLater(
      svc.fetchCatalog(),
      throwsFormatException,
    );
  });

  test('HTTP failure propagates', () async {
    final svc = service((_) async => response({'message': 'Unavailable'}, 503));

    await expectLater(
      svc.fetchCatalog(),
      throwsA(isA<ApiException>()),
    );
  });

  test('malformed JSON fails closed', () async {
    final svc = service((_) async => http.Response('not-json', 200));

    await expectLater(
      svc.fetchCatalog(),
      throwsFormatException,
    );
  });

  test('network failure propagates', () async {
    final svc = service((_) async {
      throw http.ClientException('Network unavailable');
    });

    await expectLater(
      svc.fetchCatalog(),
      throwsA(isA<http.ClientException>()),
    );
  });

  test('POST feasibility uses exact CAT-V1 payload', () async {
    final svc = service((request) async {
      expect(request.method, 'POST');
      expect(
        request.url.path,
        endsWith('/menu/eligible-pushcarts'),
      );

      expect(jsonDecode(request.body), {
        'items': [
          {'sku': 'COFFEE', 'qty': 2},
        ],
      });

      expect(request.headers['authorization'], isNull);

      return response(eligibility());
    });

    final result = await svc.fetchEligiblePushcarts(
      {'COFFEE': 2},
    );

    expect(result.pushcarts.single.id, cartId);
    expect(result.pushcarts.single.code, '503');
    expect(result.snapshotAt.isUtc, isTrue);
  });

  test('empty eligible list remains empty', () async {
    final svc = service((_) async => response(
          eligibility()..['eligiblePushcarts'] = [],
        ));

    final result = await svc.fetchEligiblePushcarts(
      {'COFFEE': 1},
    );

    expect(result.pushcarts, isEmpty);
  });

  final invalidDemands = <Map<String, int>>[
    {},
    {'COFFEE': 0},
    {'COFFEE': -1},
    {' COFFEE': 1},
    {'': 1},
    {'COFFEE': 9007199254740992},
    {List.filled(65, 'X').join(): 1},
    {for (var i = 0; i < 101; i++) 'SKU-$i': 1},
  ];

  for (var i = 0; i < invalidDemands.length; i++) {
    test('invalid demand $i never reaches HTTP', () async {
      var requests = 0;

      final svc = service((_) async {
        requests++;
        return response(eligibility());
      });

      await expectLater(
        svc.fetchEligiblePushcarts(invalidDemands[i]),
        throwsArgumentError,
      );

      expect(requests, 0);
    });
  }

  final invalidResponses = <Map<String, dynamic>>[
    {},
    eligibility()..['snapshotAt'] = 'invalid',
    eligibility()..['snapshotAt'] = '2026-02-30T00:00:00Z',
    eligibility()..['snapshotAt'] = '2026-12-31T04:00:00+00:00',
    eligibility()..['eligiblePushcarts'] = null,
    eligibility()..['eligiblePushcarts'] = ['invalid'],
    eligibility()
      ..['eligiblePushcarts'] = [
        {'id': 'invalid', 'code': '503'},
      ],
    eligibility()
      ..['eligiblePushcarts'] = [
        {'id': cartId, 'code': ''},
      ],
    eligibility()
      ..['eligiblePushcarts'] = [
        {'id': cartId, 'code': '503'},
        {'id': cartId, 'code': '504'},
      ],
    eligibility()
      ..['eligiblePushcarts'] = [
        {'id': cartId, 'code': '503'},
        {'id': productId, 'code': '503'},
      ],
  ];

  for (var i = 0; i < invalidResponses.length; i++) {
    test('invalid eligibility response $i fails closed', () async {
      final svc = service(
        (_) async => response(invalidResponses[i]),
      );

      await expectLater(
        svc.fetchEligiblePushcarts({'COFFEE': 1}),
        throwsFormatException,
      );
    });
  }
}
