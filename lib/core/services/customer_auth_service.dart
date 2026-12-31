import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'api_client.dart';

class CustomerIdentity {
  const CustomerIdentity({
    required this.id,
    required this.email,
    required this.phone,
    this.fullName,
  });

  final String id;
  final String email;
  final String phone;
  final String? fullName;

  factory CustomerIdentity.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final email = json['email'];
    final phone = json['phone'];
    final fullName = json['fullName'];

    if (id is! String || id.trim().isEmpty) {
      throw const FormatException('Invalid customer ID');
    }

    if (email is! String || !RegExp(r'^[^@\s]+@[^@\s]+$').hasMatch(email)) {
      throw const FormatException('Invalid customer email');
    }

    if (phone is! String || !RegExp(r'^62[0-9]{8,14}$').hasMatch(phone)) {
      throw const FormatException('Invalid customer phone');
    }

    if (fullName != null && fullName is! String) {
      throw const FormatException('Invalid customer name');
    }

    return CustomerIdentity(
      id: id,
      email: email,
      phone: phone,
      fullName: fullName as String?,
    );
  }
}

class CustomerAuthResult {
  const CustomerAuthResult({
    required this.customer,
    required this.token,
    required this.expiresAt,
  });

  factory CustomerAuthResult.fromJson(Map<String, dynamic> json) {
    final customer = json['customer'];
    final token = json['token'];
    final expiresAt = json['expiresAt'];

    if (customer is! Map<String, dynamic>) {
      throw const FormatException('Invalid customer response');
    }

    if (token is! String || !RegExp(r'^[a-f0-9]{64}$').hasMatch(token)) {
      throw const FormatException('Invalid customer session token');
    }

    if (expiresAt is! String) {
      throw const FormatException('Invalid customer session expiry');
    }

    final expiry = DateTime.tryParse(expiresAt);

    if (expiry == null || !DateTime.now().isBefore(expiry)) {
      throw const FormatException('Expired or invalid customer session');
    }

    return CustomerAuthResult(
      customer: CustomerIdentity.fromJson(customer),
      token: token,
      expiresAt: expiresAt,
    );
  }

  final CustomerIdentity customer;
  final String token;
  final String expiresAt;
}

class CustomerSessionStorage {
  CustomerSessionStorage({
    FlutterSecureStorage? storage,
  }) : _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'dayathree.customer.session.token';
  static const _expiryKey = 'dayathree.customer.session.expiry';
  static const _profileKey = 'dayathree.customer.session.profile';

  final FlutterSecureStorage _storage;

  Future<void> saveSession(CustomerAuthResult result) async {
    final expiry = DateTime.tryParse(result.expiresAt);

    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(result.token) ||
        expiry == null ||
        !DateTime.now().isBefore(expiry)) {
      throw const FormatException('Cannot store invalid customer session');
    }
    await clear();
    try {
      await _storage.write(key: _tokenKey, value: result.token);
      await _storage.write(key: _expiryKey, value: result.expiresAt);
      await _storage.write(
        key: _profileKey,
        value: jsonEncode({
          'id': result.customer.id,
          'email': result.customer.email,
          'phone': result.customer.phone,
          'fullName': result.customer.fullName,
        }),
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
      if (await _storage.read(key: _profileKey) != null) {
        await clear();
      }
      return null;
    }

    final expiry = expiryText == null ? null : DateTime.tryParse(expiryText);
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
    const keys = [_tokenKey, _expiryKey, _profileKey];
    var failed = false;

    for (final key in keys) {
      try {
        await _storage.delete(key: key);
      } catch (_) {
        failed = true;
      }
    }

    for (final key in keys) {
      try {
        if (await _storage.read(key: key) != null) {
          failed = true;
        }
      } catch (_) {
        failed = true;
      }
    }

    if (failed) {
      throw StateError('Customer session cleanup could not be confirmed');
    }
  }
}

class CustomerAuthService {
  CustomerAuthService(this._api);

  final ApiClient _api;

  Future<CustomerAuthResult> register({
    required String email,
    required String phone,
    required String password,
    String? fullName,
  }) async {
    final res = await _api.post(
      '/customer-auth/register',
      body: {
        'email': email.trim(),
        'phone': phone.trim(),
        'password': password,
        if (fullName != null && fullName.trim().isNotEmpty)
          'fullName': fullName.trim(),
      },
    );
    return _parseIssuedSession(res);
  }

  Future<CustomerAuthResult> login({
    required String identifier,
    required String password,
  }) async {
    final res = await _api.post(
      '/customer-auth/login',
      body: {
        'identifier': identifier.trim(),
        'password': password,
      },
    );
    return _parseIssuedSession(res);
  }

  Future<CustomerAuthResult> _parseIssuedSession(
    Map<String, dynamic> response,
  ) async {
    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid authentication response');
    }

    try {
      return CustomerAuthResult.fromJson(data);
    } on FormatException {
      final token = data['token'];

      if (token is String && RegExp(r'^[a-f0-9]{64}$').hasMatch(token)) {
        try {
          await logout(token);
        } catch (_) {
          // Best-effort revocation; server expiry still applies.
        }
      }

      rethrow;
    }
  }

  Future<CustomerIdentity> me(String token) async {
    final res = await _api.get('/customer-auth/me', token: token);
    final data = res['data'];

    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid customer identity response');
    }

    return CustomerIdentity.fromJson(data);
  }

  Future<void> logout(String token) async {
    await _api.post('/customer-auth/logout', token: token);
  }
}
