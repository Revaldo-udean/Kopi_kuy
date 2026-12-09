import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'auth_service.dart';

class SessionStorage {
  SessionStorage({
    FlutterSecureStorage? storage,
  }) : _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'dayathree.staff.session.token';
  static const _expiryKey = 'dayathree.staff.session.expiry';

  final FlutterSecureStorage _storage;

  Future<void> save(StaffSession session) async {
    if (session.isExpired) {
      throw StateError('Cannot store expired session');
    }

    await clear();

    try {
      await _storage.write(
        key: _tokenKey,
        value: session.token,
      );

      await _storage.write(
        key: _expiryKey,
        value: session.expiresAt.toUtc().toIso8601String(),
      );
    } catch (_) {
      await clear();
      rethrow;
    }
  }

  Future<String?> readValidToken() async {
    final token = await _storage.read(key: _tokenKey);
    final expiryText = await _storage.read(key: _expiryKey);

    if (token == null && expiryText == null) {
      return null;
    }

    final expiry = expiryText == null
        ? null
        : DateTime.tryParse(expiryText);

    if (token == null ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(token) ||
        expiry == null ||
        !DateTime.now().isBefore(expiry)) {
      await clear();
      return null;
    }

    return token;
  }

  Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _expiryKey);
  }
}
