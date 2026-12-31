import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:kopi_kuy/core/routes/logout_recovery_screen.dart';
import 'package:kopi_kuy/core/routes/protected_route_gate.dart';
import 'package:kopi_kuy/core/services/api_client.dart';
import 'package:kopi_kuy/core/services/staff_logout.dart';

import 'auth_hardening_test.dart' as fixtures;

const dashboardLabel = 'Synthetic Dashboard';
const loginLabel = 'Synthetic Login';
const protectedLabel = 'Synthetic Protected Content';

const deniedLabel = 'Sesi atau akses tidak valid.';
const unavailableLabel = 'Sesi tidak dapat diverifikasi.';
const recoveryLabel = 'Logout belum selesai.';
const warningLabel = 'Sesi lokal dihapus. Logout server belum terkonfirmasi.';

Future<void> openLogout(
  WidgetTester tester,
  Future<bool> Function() cleanup, {
  VoidCallback? resetTab,
  bool isStaff = true,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      routes: {
        '/login': (context) => Scaffold(
              body: Column(
                children: [
                  const Text(loginLabel),
                  Text(
                    'argument:${ModalRoute.of(context)?.settings.arguments}',
                  ),
                ],
              ),
            ),
      },
      home: Scaffold(
        body: Builder(
          builder: (context) => Column(
            children: [
              const Text(dashboardLabel),
              TextButton(
                onPressed: () {
                  StaffLogout.run(
                    context,
                    resetTab: resetTab ?? () {},
                    isStaff: isStaff,
                    cleanup: cleanup,
                  );
                },
                child: const Text('Logout'),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('Logout'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> finishNavigation(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> openGate(
  WidgetTester tester, {
  required String role,
  required Map<String, String> storage,
  required Future<http.Response> Function(http.Request) handler,
  required VoidCallback onBuild,
}) async {
  FlutterSecureStorage.setMockInitialValues(storage);

  await tester.pumpWidget(
    MaterialApp(
      home: ProtectedRouteGate(
        requiredRole: role,
        apiFactory: () => ApiClient(
          client: MockClient(handler),
        ),
        builder: (_) {
          onBuild();
          return const Scaffold(
            body: Text(protectedLabel),
          );
        },
      ),
    ),
  );

  await tester.pumpAndSettle();
}

Map<String, String> staffStorage() => {
      'dayathree.staff.session.token': fixtures.staffToken,
      'dayathree.staff.session.expiry': fixtures.futureExpiry(),
    };

Map<String, String> customerStorage() => {
      'dayathree.customer.session.token': fixtures.customerToken,
      'dayathree.customer.session.expiry': fixtures.futureExpiry(),
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('Logout navigation', () {
    testWidgets('W01 normal logout removes dashboard', (tester) async {
      var resets = 0;

      await openLogout(
        tester,
        () async => true,
        resetTab: () => resets++,
      );

      await finishNavigation(tester);

      expect(find.text(loginLabel), findsOneWidget);
      expect(find.text('argument:petugas'), findsOneWidget);
      expect(find.text(dashboardLabel), findsNothing);
      expect(resets, 1);

      final context = tester.element(find.text(loginLabel));
      expect(Navigator.of(context).canPop(), isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('W02 remote failure warns on customer login', (tester) async {
      await openLogout(
        tester,
        () async => false,
        isStaff: false,
      );

      await finishNavigation(tester);

      expect(find.text(loginLabel), findsOneWidget);
      expect(find.text('argument:null'), findsOneWidget);
      expect(find.text(warningLabel), findsOneWidget);
      expect(find.text(dashboardLabel), findsNothing);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('W03 local failure stays in recovery', (tester) async {
      var resets = 0;

      await openLogout(
        tester,
        () async => throw StateError('Synthetic cleanup failure'),
        resetTab: () => resets++,
      );

      await tester.pumpAndSettle();

      expect(find.text(recoveryLabel), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.text(dashboardLabel), findsNothing);
      expect(find.text(loginLabel), findsNothing);
      expect(resets, 0);
    });

    testWidgets('W04 successful retry navigates to login', (tester) async {
      var attempts = 0;

      await openLogout(tester, () async {
        attempts++;

        if (attempts == 1) {
          throw StateError('Synthetic transient failure');
        }

        return true;
      });

      await tester.pumpAndSettle();
      await tester.tap(find.text('Coba lagi'));
      await finishNavigation(tester);

      expect(attempts, 2);
      expect(find.text(loginLabel), findsOneWidget);
      expect(find.text(recoveryLabel), findsNothing);
      expect(find.text(dashboardLabel), findsNothing);
    });

    testWidgets('W05 failed retry remains blocked', (tester) async {
      var attempts = 0;

      await openLogout(tester, () async {
        attempts++;
        throw StateError('Synthetic persistent failure');
      });

      await tester.pumpAndSettle();
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();

      expect(attempts, 2);
      expect(find.text(recoveryLabel), findsOneWidget);
      expect(find.text(loginLabel), findsNothing);
      expect(find.text(dashboardLabel), findsNothing);
    });

    testWidgets('W06 back navigation cannot restore dashboard', (tester) async {
      await openLogout(
        tester,
        () async => throw StateError('Synthetic cleanup failure'),
      );

      await tester.pumpAndSettle();

      final context = tester.element(
        find.byType(LogoutRecoveryScreen),
      );

      expect(Navigator.of(context).canPop(), isFalse);

      await Navigator.of(context).maybePop();
      await tester.pumpAndSettle();

      expect(find.text(recoveryLabel), findsOneWidget);
      expect(find.text(dashboardLabel), findsNothing);
    });

    testWidgets('W07 pending cleanup hides previous dashboard', (tester) async {
      final pending = Completer<bool>();

      await openLogout(tester, () => pending.future);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text(dashboardLabel), findsNothing);
      expect(find.text(loginLabel), findsNothing);

      pending.complete(true);
      await finishNavigation(tester);

      expect(find.text(loginLabel), findsOneWidget);
      expect(find.text(dashboardLabel), findsNothing);
    });
  });

  group('Protected route access', () {
    testWidgets('W08 missing session denies access', (tester) async {
      var builds = 0;
      var requests = 0;

      await openGate(
        tester,
        role: 'CUSTOMER',
        storage: {},
        handler: (_) async {
          requests++;
          return fixtures.response({}, status: 500);
        },
        onBuild: () => builds++,
      );

      expect(find.text(deniedLabel), findsOneWidget);
      expect(find.text(protectedLabel), findsNothing);
      expect(builds, 0);
      expect(requests, 0);
    });

    testWidgets('W09 role mismatch denies access', (tester) async {
      var builds = 0;
      var requests = 0;

      await openGate(
        tester,
        role: 'ADMIN',
        storage: staffStorage(),
        handler: (request) async {
          requests++;

          expect(request.url.path, endsWith('/auth/me'));

          return fixtures.dataResponse(
            fixtures.staffIdentityJson(['RIDER']),
          );
        },
        onBuild: () => builds++,
      );

      expect(find.text(deniedLabel), findsOneWidget);
      expect(find.text(protectedLabel), findsNothing);
      expect(builds, 0);
      expect(requests, 1);
    });

    testWidgets('W10 unavailable verification blocks access', (tester) async {
      var builds = 0;
      var requests = 0;

      await openGate(
        tester,
        role: 'CHECKER',
        storage: staffStorage(),
        handler: (_) async {
          requests++;
          return fixtures.response({}, status: 503);
        },
        onBuild: () => builds++,
      );

      expect(find.text(unavailableLabel), findsOneWidget);
      expect(find.text(protectedLabel), findsNothing);
      expect(builds, 0);
      expect(requests, 1);

      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();

      expect(requests, 2);
      expect(builds, 0);
      expect(find.text(unavailableLabel), findsOneWidget);
    });

    testWidgets('W11 valid roles allow protected content', (tester) async {
      for (final role in ['RIDER', 'CHECKER', 'ADMIN', 'CUSTOMER']) {
        var builds = 0;
        var requests = 0;

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        await openGate(
          tester,
          role: role,
          storage: role == 'CUSTOMER' ? customerStorage() : staffStorage(),
          handler: (request) async {
            requests++;

            if (role == 'CUSTOMER') {
              expect(
                request.url.path,
                endsWith('/customer-auth/me'),
              );

              expect(
                request.headers['authorization'],
                'Bearer ${fixtures.customerToken}',
              );

              return fixtures.dataResponse(fixtures.customerJson());
            }

            expect(request.url.path, endsWith('/auth/me'));

            expect(
              request.headers['authorization'],
              'Bearer ${fixtures.staffToken}',
            );

            return fixtures.dataResponse(
              fixtures.staffIdentityJson([role]),
            );
          },
          onBuild: () => builds++,
        );

        expect(find.text(protectedLabel), findsOneWidget);
        expect(builds, greaterThan(0));
        expect(requests, 1);
      }
    });

    testWidgets('W12 dual session denies access without HTTP', (tester) async {
      var builds = 0;
      var requests = 0;

      await openGate(
        tester,
        role: 'RIDER',
        storage: {
          ...staffStorage(),
          ...customerStorage(),
        },
        handler: (_) async {
          requests++;
          return fixtures.response({}, status: 500);
        },
        onBuild: () => builds++,
      );

      expect(find.text(deniedLabel), findsOneWidget);
      expect(find.text(protectedLabel), findsNothing);
      expect(builds, 0);
      expect(requests, 0);
    });
  });
}
