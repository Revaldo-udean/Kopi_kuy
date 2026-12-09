import 'package:flutter/material.dart';

import '../routes/app_routes.dart';
import 'api_client.dart';
import 'auth_coordinator.dart';
import 'auth_service.dart';
import 'session_storage.dart';

class StaffLogout {
  StaffLogout._();

  static bool _inProgress = false;

  static Future<void> run(
    BuildContext context, {
    required VoidCallback resetTab,
  }) async {
    if (_inProgress) return;

    _inProgress = true;
    final api = ApiClient();
    final storage = SessionStorage();
    final coordinator = AuthCoordinator(
      auth: AuthService(api),
      storage: storage,
    );

    bool serverConfirmed = true;

    try {
      try {
        await coordinator.logout();
      } catch (_) {
        serverConfirmed = false;
      }

      // Never claim logout completed if local credentials remain.
      final remainingToken = await storage.readValidToken();

      if (remainingToken != null) {
        throw StateError('Local session still exists');
      }

      if (!context.mounted) return;

      final messenger = ScaffoldMessenger.of(context);

      resetTab();

      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.login,
        (route) => false,
        arguments: 'petugas',
      );

      if (!serverConfirmed) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Sesi lokal dihapus. Logout server belum terkonfirmasi.',
            ),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Logout belum selesai. Silakan coba lagi.',
            ),
          ),
        );
      }
    } finally {
      api.close();
      _inProgress = false;
    }
  }
}
