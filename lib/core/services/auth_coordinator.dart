import 'api_client.dart';
import 'auth_service.dart';
import 'session_storage.dart';

enum StaffDestination {
  rider,
  checker,
}

class AuthCoordinator {
  AuthCoordinator({
    required this.auth,
    required this.storage,
  });

  final AuthService auth;
  final SessionStorage storage;

  StaffDestination _destinationFor(StaffIdentity identity) {
    final rider = identity.hasRole('RIDER');
    final checker = identity.hasRole('CHECKER');

    // Fail closed when no role or ambiguous roles exist.
    if (rider == checker) {
      throw StateError('Unsupported or ambiguous staff role');
    }

    return rider
        ? StaffDestination.rider
        : StaffDestination.checker;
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

      await storage.save(session);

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
      return _destinationFor(identity);
    } on ApiException catch (error) {
      // Only confirmed invalid sessions are removed.
      if (error.statusCode == 401 ||
          error.statusCode == 403) {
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
