import 'api_client.dart';
import 'auth_service.dart';
import 'session_storage.dart';
import 'session_lifecycle.dart';
import 'account_state_reset.dart';

class UnsupportedStaffRoleException implements Exception {
  const UnsupportedStaffRoleException();
}

enum StaffDestination {
  rider,
  checker,
  master,
}

class AuthCoordinator {
  AuthCoordinator({
    required this.auth,
    required this.storage,
    this.lifecycle,
  });

  final AuthService auth;
  final SessionStorage storage;
  final SessionLifecycle? lifecycle;

  StaffDestination _destinationFor(StaffIdentity identity) {
    if (identity.roles.length != 1) {
      throw const UnsupportedStaffRoleException();
    }

    return switch (identity.roles.single) {
      'RIDER' => StaffDestination.rider,
      'CHECKER' => StaffDestination.checker,
      'ADMIN' => StaffDestination.master,
      _ => throw const UnsupportedStaffRoleException(),
    };
  }

  Future<StaffDestination> login({
    required String email,
    required String password,
  }) async {
    final session = await auth.login(
      email: email,
      password: password,
    );

    try {
      if (session.isExpired) {
        throw StateError('Session already expired');
      }

      final identity = await auth.me(session.token);
      final destination = _destinationFor(identity);

      await lifecycle?.clearPreviousSessions();
      await storage.save(session);
      AccountStateReset.hydrateStaff(identity);

      return destination;
    } catch (_) {
      // Session was created, but app onboarding failed.
      // Best-effort server revocation.
      try {
        await auth.logout(session.token);
      } catch (_) {
        // Server expiry remains an independent safeguard.
      }

      rethrow;
    }
  }

  Future<StaffDestination?> restore() async {
    final token = await storage.readValidToken();

    if (token == null) {
      return null;
    }

    try {
      final identity = await auth.me(token);
      final destination = _destinationFor(identity);

      AccountStateReset.run();
      AccountStateReset.hydrateStaff(identity);

      return destination;
    } on UnsupportedStaffRoleException {
      try {
        await auth.logout(token);
      } catch (_) {
        // Best-effort revocation.
      } finally {
        await storage.clear();
      }
      return null;
    } on ApiException catch (error) {
      // Only confirmed invalid sessions are removed.
      if (error.statusCode == 401 || error.statusCode == 403) {
        await storage.clear();
        return null;
      }

      rethrow;
    }
  }

  Future<void> logout() async {
    final token = await storage.readValidToken();

    try {
      if (token != null) {
        await auth.logout(token);
      }
    } finally {
      // Remove local credentials even if the network fails.
      await storage.clear();
    }
  }
}
