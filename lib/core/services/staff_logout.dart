import 'package:flutter/material.dart';

import '../routes/logout_recovery_screen.dart';

class StaffLogout {
  StaffLogout._();

  static final Expando<bool> _inProgress = Expando<bool>('logout-in-progress');

  static Future<void> run(
    BuildContext context, {
    required VoidCallback resetTab,
    bool isStaff = true,
    Future<bool> Function()? cleanup,
  }) async {
    if (!context.mounted) return;

    final navigator = Navigator.of(
      context,
      rootNavigator: true,
    );

    if (_inProgress[navigator] == true) return;

    _inProgress[navigator] = true;

    try {
      await navigator.pushAndRemoveUntil<void>(
        PageRouteBuilder<void>(
          opaque: true,
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          pageBuilder: (_, animation, secondaryAnimation) =>
              LogoutRecoveryScreen(
            resetTab: resetTab,
            isStaff: isStaff,
            cleanup: cleanup,
          ),
        ),
        (_) => false,
      );
    } finally {
      _inProgress[navigator] = null;
    }
  }
}
