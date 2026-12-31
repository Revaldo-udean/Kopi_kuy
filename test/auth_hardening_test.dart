import 'dart:convert';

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
import 'package:kopi_kuy/models/user.dart';
import 'package:kopi_kuy/models/nav_state.dart';
import 'package:kopi_kuy/services/kuy_bareng_service.dart';

final staffToken = List.filled(64, 'a').join();
final customerToken = List.filled(64, 'b').join();

String futureExpiry() =>
    DateTime.now().toUtc().add(const Duration(hours: 1)).toIso8601String();

String pastExpiry() =>
    DateTime.now().toUtc().subtract(const Duration(hours: 1)).toIso8601String();

Map<String, dynamic> customerJson() => {
      'id': 'synthetic-customer',
      'email': 'customer@example.invalid',
      'phone': '6281234567890',
      'fullName': 'Synthetic Customer',
    };

Map<String, dynamic> customerSessionJson() => {
      'customer': customerJson(),
      'token': customerToken,
      'expiresAt': futureExpiry(),
    };

Map<String, dynamic> staffIdentityJson(List<String> roles) => {
      'userId': 'synthetic-staff',
      'email': 'staff@example.invalid',
      'fullName': 'Synthetic Staff',
      'roles': roles,
    };

Map<String, dynamic> staffSessionJson() => {
      'token': staffToken,
      'expiresAt': futureExpiry(),
    };

http.Response response(
  Map<String, dynamic> body, {
  int status = 200,
}) =>
    http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

http.Response dataResponse(
  Map<String, dynamic> data, {
  int status = 200,
}) =>
    response({'data': data}, status: status);

ApiClient mockApi(
  Future<http.Response> Function(http.Request) handler,
) {
  final api = ApiClient(client: MockClient(handler));
  addTearDown(api.close);
  return api;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    AccountStateReset.run();
  });

  group('Customer identity contract', () {
    test('accepts valid identity', () {
      final identity = CustomerIdentity.fromJson(customerJson());

      expect(identity.id, 'synthetic-customer');
      expect(identity.phone, '6281234567890');
    });

    test('accepts optional null full name', () {
      final identity = CustomerIdentity.fromJson({
        ...customerJson(),
        'fullName': null,
      });

      expect(identity.fullName, isNull);
    });

    final invalidFields = <String, dynamic>{
      'id': '',
      'email': 'invalid-email',
      'phone': '081234567890',
      'fullName': 123,
    };

    for (final entry in invalidFields.entries) {
      test('rejects invalid ${entry.key}', () {
        expect(
          () => CustomerIdentity.fromJson({
            ...customerJson(),
            entry.key: entry.value,
          }),
          throwsFormatException,
        );
      });
    }
  });

  group('Session response contract', () {
    test('accepts valid customer session', () {
      final result = CustomerAuthResult.fromJson(customerSessionJson());

      expect(result.token, customerToken);
    });

    test('rejects malformed customer token', () {
      expect(
        () => CustomerAuthResult.fromJson({
          ...customerSessionJson(),
          'token': 'invalid',
        }),
        throwsFormatException,
      );
    });

    test('rejects expired customer session', () {
      expect(
        () => CustomerAuthResult.fromJson({
          ...customerSessionJson(),
          'expiresAt': pastExpiry(),
        }),
        throwsFormatException,
      );
    });

    test('rejects malformed customer expiry', () {
      expect(
        () => CustomerAuthResult.fromJson({
          ...customerSessionJson(),
          'expiresAt': 'not-a-date',
        }),
        throwsFormatException,
      );
    });

    test('rejects malformed staff token', () {
      expect(
        () => StaffSession.fromJson({
          ...staffSessionJson(),
          'token': 'invalid',
        }),
        throwsFormatException,
      );
    });

    test('detects expired staff session', () {
      final session = StaffSession.fromJson({
        ...staffSessionJson(),
        'expiresAt': pastExpiry(),
      });

      expect(session.isExpired, isTrue);
    });

    test('rejects non-string staff roles', () {
      expect(
        () => StaffIdentity.fromJson({
          ...staffIdentityJson(['RIDER']),
          'roles': [123],
        }),
        throwsFormatException,
      );
    });
  });

  group('Secure storage', () {
    test('staff save, read and clear', () async {
      final storage = SessionStorage();

      await storage.save(
        StaffSession.fromJson(staffSessionJson()),
      );

      expect(await storage.readValidToken(), staffToken);

      await storage.clear();

      expect(await storage.readValidToken(), isNull);
    });

    test('customer save, read and clear', () async {
      final storage = CustomerSessionStorage();

      await storage.saveSession(
        CustomerAuthResult.fromJson(customerSessionJson()),
      );

      expect(await storage.readValidToken(), customerToken);

      await storage.clear();

      expect(await storage.readValidToken(), isNull);
    });

    test('expired staff token is discarded', () async {
      FlutterSecureStorage.setMockInitialValues({
        'dayathree.staff.session.token': staffToken,
        'dayathree.staff.session.expiry': pastExpiry(),
      });

      expect(await SessionStorage().readValidToken(), isNull);

      expect(
        await const FlutterSecureStorage().read(
          key: 'dayathree.staff.session.token',
        ),
        isNull,
      );
    });

    test('expired customer session clears stored profile', () async {
      FlutterSecureStorage.setMockInitialValues({
        'dayathree.customer.session.token': customerToken,
        'dayathree.customer.session.expiry': pastExpiry(),
        'dayathree.customer.session.profile': '{}',
      });

      expect(
        await CustomerSessionStorage().readValidToken(),
        isNull,
      );

      expect(
        await const FlutterSecureStorage().read(
          key: 'dayathree.customer.session.profile',
        ),
        isNull,
      );
    });

    test('partial staff session is discarded', () async {
      FlutterSecureStorage.setMockInitialValues({
        'dayathree.staff.session.token': staffToken,
      });

      expect(await SessionStorage().readValidToken(), isNull);
    });

    test('partial customer session is discarded', () async {
      FlutterSecureStorage.setMockInitialValues({
        'dayathree.customer.session.token': customerToken,
      });

      expect(
        await CustomerSessionStorage().readValidToken(),
        isNull,
      );
    });
  });

  group('Staff authentication coordinator', () {
    final destinations = {
      'RIDER': StaffDestination.rider,
      'CHECKER': StaffDestination.checker,
      'ADMIN': StaffDestination.master,
    };

    for (final entry in destinations.entries) {
      test('${entry.key} maps to ${entry.value.name}', () async {
        final api = mockApi((request) async {
          if (request.url.path.endsWith('/auth/login')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;

            expect(body['email'], 'staff@example.invalid');

            return dataResponse(staffSessionJson(), status: 201);
          }

          if (request.url.path.endsWith('/auth/me')) {
            expect(
              request.headers['authorization'],
              'Bearer $staffToken',
            );

            return dataResponse(
              staffIdentityJson([entry.key]),
            );
          }

          fail('Unexpected request: ${request.url.path}');
        });

        final storage = SessionStorage();

        final coordinator = AuthCoordinator(
          auth: AuthService(api),
          storage: storage,
          lifecycle: SessionLifecycle(api),
        );

        expect(
          await coordinator.login(
            email: ' STAFF@example.invalid ',
            password: 'SyntheticPassword123!',
          ),
          entry.value,
        );

        expect(await storage.readValidToken(), staffToken);
      });
    }

    final rejectedRoles = <List<String>>[
      [],
      ['UNKNOWN'],
      ['RIDER', 'ADMIN'],
    ];

    for (final roles in rejectedRoles) {
      test('rejects unsupported roles $roles', () async {
        var revoked = false;

        final api = mockApi((request) async {
          if (request.url.path.endsWith('/auth/login')) {
            return dataResponse(staffSessionJson(), status: 201);
          }

          if (request.url.path.endsWith('/auth/me')) {
            return dataResponse(staffIdentityJson(roles));
          }

          if (request.url.path.endsWith('/auth/logout')) {
            revoked = true;
            return response({}, status: 201);
          }

          fail('Unexpected request: ${request.url.path}');
        });

        final storage = SessionStorage();

        final coordinator = AuthCoordinator(
          auth: AuthService(api),
          storage: storage,
          lifecycle: SessionLifecycle(api),
        );

        await expectLater(
          coordinator.login(
            email: 'staff@example.invalid',
            password: 'SyntheticPassword123!',
          ),
          throwsA(isA<UnsupportedStaffRoleException>()),
        );

        expect(revoked, isTrue);
        expect(await storage.readValidToken(), isNull);
      });
    }

    for (final status in [401, 403, 503]) {
      test('restore handles HTTP $status', () async {
        final storage = SessionStorage();

        await storage.save(
          StaffSession.fromJson(staffSessionJson()),
        );

        final api = mockApi((request) async {
          expect(request.url.path, endsWith('/auth/me'));

          return response(
            {'message': 'Synthetic failure'},
            status: status,
          );
        });

        final coordinator = AuthCoordinator(
          auth: AuthService(api),
          storage: storage,
        );

        if (status == 503) {
          await expectLater(
            coordinator.restore(),
            throwsA(isA<ApiException>()),
          );

          expect(await storage.readValidToken(), staffToken);
        } else {
          expect(await coordinator.restore(), isNull);
          expect(await storage.readValidToken(), isNull);
        }
      });
    }
  });

  group('Customer authentication service', () {
    test('login trims identifier and parses issued session', () async {
      final api = mockApi((request) async {
        expect(request.url.path, endsWith('/customer-auth/login'));

        final body = jsonDecode(request.body) as Map<String, dynamic>;

        expect(body['identifier'], 'customer@example.invalid');

        return dataResponse(customerSessionJson(), status: 201);
      });

      final result = await CustomerAuthService(api).login(
        identifier: ' customer@example.invalid ',
        password: 'SyntheticPassword123!',
      );

      expect(result.token, customerToken);
    });

    test('malformed issued identity triggers revocation', () async {
      var revoked = false;

      final api = mockApi((request) async {
        if (request.url.path.endsWith('/customer-auth/login')) {
          return dataResponse({
            ...customerSessionJson(),
            'customer': {
              ...customerJson(),
              'id': '',
            },
          }, status: 201);
        }

        if (request.url.path.endsWith('/customer-auth/logout')) {
          expect(
            request.headers['authorization'],
            'Bearer $customerToken',
          );

          revoked = true;
          return response({}, status: 201);
        }

        fail('Unexpected request: ${request.url.path}');
      });

      await expectLater(
        CustomerAuthService(api).login(
          identifier: 'customer@example.invalid',
          password: 'SyntheticPassword123!',
        ),
        throwsFormatException,
      );

      expect(revoked, isTrue);
    });

    test('me rejects malformed response envelope', () async {
      final api = mockApi((request) async {
        expect(request.url.path, endsWith('/customer-auth/me'));

        return response({'data': []});
      });

      await expectLater(
        CustomerAuthService(api).me(customerToken),
        throwsFormatException,
      );
    });
  });

  group('Cross-account session lifecycle', () {
    for (final remoteFailure in [false, true]) {
      test('clears both sessions; remote failure=$remoteFailure', () async {
        final staffStorage = SessionStorage();
        final customerStorage = CustomerSessionStorage();

        await staffStorage.save(
          StaffSession.fromJson(staffSessionJson()),
        );

        await customerStorage.saveSession(
          CustomerAuthResult.fromJson(customerSessionJson()),
        );

        AccountStateReset.hydrateCustomer(
          CustomerIdentity.fromJson(customerJson()),
        );

        mainTab.value = 2;
        KuyBarengService.activeRoomCode = 'SYNTHETIC';

        final revoked = <String>[];

        final api = mockApi((request) async {
          final path = request.url.path;

          if (path.endsWith('/customer-auth/logout')) {
            expect(
              request.headers['authorization'],
              'Bearer $customerToken',
            );

            revoked.add('customer');
            return response({}, status: 201);
          }

          if (path.endsWith('/auth/logout')) {
            expect(
              request.headers['authorization'],
              'Bearer $staffToken',
            );

            revoked.add('staff');

            return response(
              {},
              status: remoteFailure ? 503 : 201,
            );
          }

          fail('Unexpected request: $path');
        });

        final confirmed = await SessionLifecycle(api).clearPreviousSessions();

        expect(confirmed, !remoteFailure);
        expect(revoked, ['staff', 'customer']);
        expect(await staffStorage.readValidToken(), isNull);
        expect(await customerStorage.readValidToken(), isNull);
        expect(UserProfile.instance.name, isEmpty);
        expect(mainTab.value, 0);
        expect(KuyBarengService.activeRoomCode, isNull);
      });
    }

    test('customer identity hydration uses email fallback', () {
      AccountStateReset.hydrateCustomer(
        CustomerIdentity.fromJson({
          ...customerJson(),
          'fullName': null,
        }),
      );

      expect(
        UserProfile.instance.name,
        'customer@example.invalid',
      );

      AccountStateReset.run();

      expect(UserProfile.instance.name, isEmpty);
    });
  });
}
