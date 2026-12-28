import 'package:flutter/material.dart';

import 'core/routes/app_routes.dart';
import 'core/routes/startup_auth_gate.dart';
import 'core/theme/app_theme.dart';

void main() {
  runApp(const KopiKuyApp());
}

class KopiKuyApp extends StatelessWidget {
  const KopiKuyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kopi Kuy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.splash,
      routes: {
        ...AppRoutes.pages,
        AppRoutes.splash: (_) => const StartupAuthGate(),
      },
    );
  }
}
