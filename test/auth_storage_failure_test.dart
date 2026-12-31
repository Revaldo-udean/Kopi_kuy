import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:kopi_kuy/core/services/account_state_reset.dart';
import 'package:kopi_kuy/core/services/api_client.dart';
import 'package:kopi_kuy/core/services/auth_coordinator.dart';
import 'package:kopi_kuy/core/services/auth_service.dart';
import 'package:kopi_kuy/core/services/customer_auth_service.dart';
import 'package:kopi_kuy/core/services/session_lifecycle.dart';
import 'package:kopi_kuy/core/services/session_storage.dart';
import 'package:kopi_kuy/models/nav_state.dart';
import 'package:kopi_kuy/models/user.dart';
import 'package:kopi_kuy/services/kuy_bareng_service.dart';

const staffTokenKey = 'dayathree.staff.session.token';
const staffExpiryKey = 'dayathree.staff.session.expiry';
const customerTokenKey = 'dayathree.customer.session.token';
const customerExpiryKey = 'dayathree.customer.session.expiry';
const customerProfileKey = 'dayathree.customer.session.profile';

const staffKeys = [staffTokenKey, staffExpiryKey];
const customerKeys = [
  customerTokenKey,
  customerExpiryKey,
  customerProfileKey,
];

final staffToken = List.filled(64, 'a').join();
final customerToken = List.filled(64, 'b').join();

String expiry() =>
    DateTime.now().toUtc().add(const Duration(hours: 1)).toIso8601String();

class FaultStorage extends FlutterSecureStorage {
  FaultStorage() : super();

  final values = <String, String>{};
  final readAttempts = <String>[];
  final deleteAttempts = <String>[];

  final failReadOnce = <String>{};
  final failReadAlways = <String>{};
  final failDelete = <String>{};
  final silentDelete = <String>{};

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    readAttempts.add(key);

    if (failReadAlways.contains(key) || failReadOnce.remove(key)) {
      throw StateError('Synthetic storage read failure');
    }

    return values[key];
  }

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    deleteAttempts.add(key);

    if (failDelete.contains(key)) {
      throw StateError('Synthetic storage delete failure');
    }

    if (!silentDelete.contains(key)) {
      values.remove(key);
    }
  }
}

FaultStorage seededStorage() {
  return FaultStorage()
    ..values.addAll({
      staffTokenKey: staffToken,
      staffExpiryKey: expiry(),
      customerTokenKey: customerToken,
      customerExpiryKey: expiry(),
      customerProfileKey: '{"id":"synthetic-customer"}',
      'unrelated.key': 'preserve-me',
    });
}

ApiClient mockApi(
  List<String> revoked, {
  bool remoteFailure = false,
}) {
  final api = ApiClient(
    client: MockClient((request) async {
      if (request.url.path.endsWith('/customer-auth/logout')) {
        expect(
          request.headers['authorization'],
          'Bearer $customerToken',
        );
        revoked.add('customer');
      } else if (request.url.path.endsWith('/auth/logout')) {
        expect(
          request.headers['authorization'],
          'Bearer $staffToken',
        );
        revoked.add('staff');
      } else {
        fail('Unexpected HTTP request: ${request.url.path}');
      }

      return http.Response(
        '{}',
        remoteFailure ? 503 : 201,
        headers: {'content-type': 'application/json'},
      );
    }),
  );

  addTearDown(api.close);
  return api;
}

SessionLifecycle lifecycle(
  ApiClient api,
  FaultStorage storage,
) =>
    SessionLifecycle(
      api,
      staffStorage: SessionStorage(storage: storage),
      customerStorage: CustomerSessionStorage(storage: storage),
    );

void seedAccountState() {
  AccountStateReset.hydrateCustomer(
    const CustomerIdentity(
      id: 'synthetic-customer',
      email: 'customer@example.invalid',
      phone: '6281234567890',
      fullName: 'Previous Account',
    ),
  );

  mainTab.value = 2;
  KuyBarengService.activeRoomCode = 'SYNTHETIC';
}

void expectAccountReset() {
  expect(UserProfile.instance.name, isEmpty);
  expect(mainTab.value, 0);
  expect(KuyBarengService.activeRoomCode, isNull);
}

void expectUnrelatedPreserved(FaultStorage storage) {
  expect(storage.values['unrelated.key'], 'preserve-me');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AccountStateReset.run();
  });

  tearDown(() {
    AccountStateReset.run();
  });

  group('Independent session read failures', () {
    for (final failedKey in [
      staffTokenKey,
      customerTokenKey,
    ]) {
      test('continues cleanup after read failure: $failedKey', () async {
        final storage = seededStorage();
        storage.failReadOnce.add(failedKey);

        final revoked = <String>[];
        final api = mockApi(revoked);

        seedAccountState();

        final confirmed = await lifecycle(api, storage).clearPreviousSessions();

        expect(confirmed, isFalse);

        expect(
          revoked,
          failedKey == staffTokenKey ? ['customer'] : ['staff'],
        );

        for (final key in [...staffKeys, ...customerKeys]) {
          expect(storage.values.containsKey(key), isFalse);
          expect(storage.deleteAttempts, contains(key));
        }

        expectAccountReset();
        expectUnrelatedPreserved(storage);
      });
    }
  });

  group('Storage delete failures', () {
    for (final failedKey in [
      ...staffKeys,
      ...customerKeys,
    ]) {
      test('attempts all keys despite delete failure: $failedKey', () async {
        final storage = seededStorage();
        storage.failDelete.add(failedKey);

        final revoked = <String>[];
        final api = mockApi(revoked);

        seedAccountState();

        await expectLater(
          lifecycle(api, storage).clearPreviousSessions(),
          throwsStateError,
        );

        expect(revoked, ['staff', 'customer']);

        for (final key in [...staffKeys, ...customerKeys]) {
          expect(storage.deleteAttempts, contains(key));

          expect(
            storage.values.containsKey(key),
            key == failedKey,
          );
        }

        expectAccountReset();
        expectUnrelatedPreserved(storage);
      });
    }
  });

  group('Raw key verification', () {
    for (final failedKey in [
      staffTokenKey,
      customerTokenKey,
      customerProfileKey,
    ]) {
      test('detects silent delete failure: $failedKey', () async {
        final storage = seededStorage();
        storage.silentDelete.add(failedKey);

        final revoked = <String>[];
        final api = mockApi(revoked);

        seedAccountState();

        await expectLater(
          lifecycle(api, storage).clearPreviousSessions(),
          throwsStateError,
        );

        expect(storage.deleteAttempts, contains(failedKey));
        expect(storage.values.containsKey(failedKey), isTrue);
        expect(revoked, ['staff', 'customer']);

        expectAccountReset();
        expectUnrelatedPreserved(storage);
      });
    }

    for (final failedKey in [
      staffTokenKey,
      customerProfileKey,
    ]) {
      test('rejects unconfirmed cleanup: $failedKey', () async {
        final storage = seededStorage();
        storage.failReadAlways.add(failedKey);

        final revoked = <String>[];
        final api = mockApi(revoked);

        seedAccountState();

        await expectLater(
          lifecycle(api, storage).clearPreviousSessions(),
          throwsStateError,
        );

        for (final key in [...staffKeys, ...customerKeys]) {
          expect(storage.deleteAttempts, contains(key));
          expect(storage.values.containsKey(key), isFalse);
        }

        expectAccountReset();
        expectUnrelatedPreserved(storage);
      });
    }
  });

  group('Orphan customer profile', () {
    test('clears profile without token or expiry', () async {
      final storage = FaultStorage()
        ..values[customerProfileKey] = '{"id":"orphan"}'
        ..values['unrelated.key'] = 'preserve-me';

      final customer = CustomerSessionStorage(storage: storage);

      expect(await customer.readValidToken(), isNull);

      expect(
        storage.values.containsKey(customerProfileKey),
        isFalse,
      );

      expectUnrelatedPreserved(storage);
    });

    test('rejects orphan profile that cannot be deleted', () async {
      final storage = FaultStorage()
        ..values[customerProfileKey] = '{"id":"orphan"}'
        ..silentDelete.add(customerProfileKey);

      final customer = CustomerSessionStorage(storage: storage);

      await expectLater(
        customer.readValidToken(),
        throwsStateError,
      );

      expect(
        storage.values.containsKey(customerProfileKey),
        isTrue,
      );
    });
  });

  group('Cleanup retry and remote failure', () {
    test('retry clears remaining keys after transient failure', () async {
      final storage = seededStorage();
      storage.failDelete.add(customerProfileKey);

      final revoked = <String>[];
      final api = mockApi(revoked);

      final service = lifecycle(api, storage);

      await expectLater(
        service.clearPreviousSessions(),
        throwsStateError,
      );

      storage.failDelete.clear();

      expect(await service.clearPreviousSessions(), isTrue);

      for (final key in [...staffKeys, ...customerKeys]) {
        expect(storage.values.containsKey(key), isFalse);
      }

      expectAccountReset();
      expectUnrelatedPreserved(storage);
    });

    test('both remote failures still clear local sessions', () async {
      final storage = seededStorage();

      final revoked = <String>[];
      final api = mockApi(revoked, remoteFailure: true);

      seedAccountState();

      expect(
        await lifecycle(api, storage).clearPreviousSessions(),
        isFalse,
      );

      expect(revoked, ['staff', 'customer']);

      for (final key in [...staffKeys, ...customerKeys]) {
        expect(storage.values.containsKey(key), isFalse);
      }

      expectAccountReset();
      expectUnrelatedPreserved(storage);
    });
  });

  test('staff login rejects unconfirmed previous cleanup', () async {
    final storage = seededStorage();
    storage.failDelete.add(customerProfileKey);

    final revoked = <String>[];
    final newToken = List.filled(64, 'c').join();

    final api = ApiClient(
      client: MockClient((request) async {
        final path = request.url.path;

        if (path.endsWith('/auth/login')) {
          return http.Response(
            '{"data":{"token":"$newToken","expiresAt":"${expiry()}"}}',
            201,
            headers: {'content-type': 'application/json'},
          );
        }

        if (path.endsWith('/auth/me')) {
          return http.Response(
            '{"data":{"userId":"synthetic-new-staff",'
            '"email":"staff@example.invalid",'
            '"fullName":"New Staff","roles":["RIDER"]}}',
            200,
            headers: {'content-type': 'application/json'},
          );
        }

        if (path.endsWith('/logout')) {
          revoked.add(request.headers['authorization'] ?? '');
          return http.Response('{}', 201);
        }

        fail('Unexpected HTTP request: $path');
      }),
    );

    addTearDown(api.close);

    final coordinator = AuthCoordinator(
      auth: AuthService(api),
      storage: SessionStorage(storage: storage),
      lifecycle: lifecycle(api, storage),
    );

    seedAccountState();

    await expectLater(
      coordinator.login(
        email: 'staff@example.invalid',
        password: 'SyntheticPassword123!',
      ),
      throwsStateError,
    );

    expect(storage.values[staffTokenKey], isNull);
    expect(storage.values.values, isNot(contains(newToken)));
    expect(revoked, contains('Bearer $newToken'));
    expectAccountReset();
    expectUnrelatedPreserved(storage);
  });
}
