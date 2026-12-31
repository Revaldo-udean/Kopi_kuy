import 'account_state_reset.dart';
import 'api_client.dart';
import 'auth_service.dart';
import 'customer_auth_service.dart';
import 'session_storage.dart';

class SessionLifecycle {
  SessionLifecycle(
    ApiClient api, {
    SessionStorage? staffStorage,
    CustomerSessionStorage? customerStorage,
  })  : _staffAuth = AuthService(api),
        _customerAuth = CustomerAuthService(api),
        _staffStorage = staffStorage ?? SessionStorage(),
        _customerStorage = customerStorage ?? CustomerSessionStorage();

  final AuthService _staffAuth;
  final CustomerAuthService _customerAuth;

  final SessionStorage _staffStorage;
  final CustomerSessionStorage _customerStorage;

  Future<bool> clearPreviousSessions() async {
    var serverConfirmed = true;
    var localConfirmed = true;

    try {
      try {
        final token = await _staffStorage.readValidToken();
        if (token != null) {
          await _staffAuth.logout(token);
        }
      } catch (_) {
        serverConfirmed = false;
      }

      try {
        final token = await _customerStorage.readValidToken();
        if (token != null) {
          await _customerAuth.logout(token);
        }
      } catch (_) {
        serverConfirmed = false;
      }
    } finally {
      try {
        await _staffStorage.clear();
      } catch (_) {
        localConfirmed = false;
      }

      try {
        await _customerStorage.clear();
      } catch (_) {
        localConfirmed = false;
      }

      AccountStateReset.run();
    }

    if (!localConfirmed) {
      throw StateError('Previous sessions could not be cleared');
    }

    return serverConfirmed;
  }
}
