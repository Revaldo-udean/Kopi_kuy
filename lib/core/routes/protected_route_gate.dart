import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/customer_auth_service.dart';
import '../services/session_storage.dart';

enum _AccessResult {
  allowed,
  denied,
  unavailable,
}

class ProtectedRouteGate extends StatefulWidget {
  const ProtectedRouteGate({
    super.key,
    required this.requiredRole,
    required this.builder,
    this.apiFactory,
  });

  final String requiredRole;
  final WidgetBuilder builder;
  final ApiClient Function()? apiFactory;

  @override
  State<ProtectedRouteGate> createState() => _ProtectedRouteGateState();
}

class _ProtectedRouteGateState extends State<ProtectedRouteGate> {
  late Future<_AccessResult> _access;

  @override
  void initState() {
    super.initState();
    _access = _validate();
  }

  Future<_AccessResult> _validate() async {
    final api = widget.apiFactory?.call() ?? ApiClient();

    try {
      final staffToken = await SessionStorage().readValidToken();
      final customerToken = await CustomerSessionStorage().readValidToken();

      if (staffToken != null && customerToken != null) {
        return _AccessResult.denied;
      }

      if (widget.requiredRole == 'CUSTOMER') {
        final storage = CustomerSessionStorage();
        final token = await storage.readValidToken();

        if (token == null) {
          return _AccessResult.denied;
        }

        try {
          await CustomerAuthService(api).me(token);
          return _AccessResult.allowed;
        } on ApiException catch (error) {
          if (error.statusCode == 401 || error.statusCode == 403) {
            await storage.clear();
            return _AccessResult.denied;
          }
          rethrow;
        }
      }

      final storage = SessionStorage();
      final token = await storage.readValidToken();

      if (token == null) {
        return _AccessResult.denied;
      }

      try {
        final identity = await AuthService(api).me(token);

        if (identity.roles.length != 1 ||
            identity.roles.single != widget.requiredRole) {
          return _AccessResult.denied;
        }

        return _AccessResult.allowed;
      } on ApiException catch (error) {
        if (error.statusCode == 401 || error.statusCode == 403) {
          await storage.clear();
          return _AccessResult.denied;
        }
        rethrow;
      }
    } catch (_) {
      return _AccessResult.unavailable;
    } finally {
      api.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_AccessResult>(
      future: _access,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.data == _AccessResult.allowed) {
          return widget.builder(context);
        }

        final unavailable = snapshot.data == _AccessResult.unavailable;

        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    unavailable
                        ? 'Sesi tidak dapat diverifikasi.'
                        : 'Sesi atau akses tidak valid.',
                    textAlign: TextAlign.center,
                  ),
                  if (unavailable)
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _access = _validate();
                        });
                      },
                      child: const Text('Coba lagi'),
                    ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        '/login',
                        (_) => false,
                      );
                    },
                    child: const Text('Kembali ke login'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
