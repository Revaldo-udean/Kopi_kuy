import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../../models/nav_state.dart';
import '../services/auth_coordinator.dart';
import '../services/customer_auth_service.dart';
import '../services/auth_service.dart';
import '../services/session_storage.dart';
import '../services/session_lifecycle.dart';
import '../services/account_state_reset.dart';
import '../../screens/onboarding/splash_screen.dart';
import 'app_routes.dart';

class StartupAuthGate extends StatefulWidget {
  const StartupAuthGate({super.key});

  @override
  State<StartupAuthGate> createState() => _StartupAuthGateState();
}

class _StartupAuthGateState extends State<StartupAuthGate> {
  final ApiClient _api = ApiClient();
  late final CustomerAuthService _customerAuth = CustomerAuthService(_api);
  final CustomerSessionStorage _customerStorage = CustomerSessionStorage();

  late final AuthCoordinator _auth = AuthCoordinator(
    auth: AuthService(_api),
    storage: SessionStorage(),
  );

  bool _loading = true;
  bool _showCustomerOnboarding = false;
  bool _networkError = false;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    setState(() {
      _loading = true;
      _networkError = false;
    });

    try {
      final staffToken = await SessionStorage().readValidToken();
      final existingCustomerToken = await _customerStorage.readValidToken();

      if (staffToken != null && existingCustomerToken != null) {
        await SessionLifecycle(_api).clearPreviousSessions();

        if (!mounted) return;

        Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.login,
          (_) => false,
        );
        return;
      }

      final destination = await _auth.restore();

      if (!mounted) return;

      if (destination == null) {
        final customerToken = await _customerStorage.readValidToken();
        if (customerToken != null) {
          try {
            final identity = await _customerAuth.me(customerToken);
            if (!mounted) return;

            AccountStateReset.run();
            AccountStateReset.hydrateCustomer(identity);
            mainTab.value = 0;
            Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.home,
              (route) => false,
            );
            return;
          } on ApiException catch (error) {
            if (error.statusCode == 401 || error.statusCode == 403) {
              await _customerStorage.clear();
            } else {
              rethrow;
            }
          }
        }

        if (!mounted) return;

        AccountStateReset.run();
        setState(() {
          _showCustomerOnboarding = true;
          _loading = false;
        });
        return;
      }

      final route = switch (destination) {
        StaffDestination.rider => AppRoutes.rider,
        StaffDestination.checker => AppRoutes.checker,
        StaffDestination.master => AppRoutes.master,
      };

      Navigator.of(context).pushNamedAndRemoveUntil(
        route,
        (route) => false,
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _networkError = true;
      });
    }
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_showCustomerOnboarding) {
      return const SplashScreen();
    }

    if (_loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_networkError) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48),
                  const SizedBox(height: 16),
                  const Text(
                    'Tidak dapat memverifikasi sesi',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Sesi belum dapat divalidasi. Silakan coba lagi atau masuk ulang.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _restoreSession,
                    child: const Text('Coba Lagi'),
                  ),
                  TextButton(
                    onPressed: () async {
                      try {
                        await SessionLifecycle(_api).clearPreviousSessions();

                        if (!mounted) return;

                        Navigator.of(this.context).pushNamedAndRemoveUntil(
                          AppRoutes.login,
                          (_) => false,
                        );
                      } catch (_) {
                        if (!mounted) return;

                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Sesi lokal belum dapat dibersihkan.',
                            ),
                          ),
                        );
                      }
                    },
                    child: const Text('Masuk Ulang'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
