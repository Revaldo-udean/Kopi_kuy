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
    return CustomerIdentity(
      id: (json['id'] ?? json['customerId'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      fullName: json['fullName']?.toString(),
    );
  }
}

class CustomerAuthResult {
  const CustomerAuthResult({
    required this.customer,
    required this.token,
    required this.expiresAt,
  });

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
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _expiryKey);
    await _storage.delete(key: _profileKey);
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
    final data = (res['data'] as Map).cast<String, dynamic>();
    return CustomerAuthResult(
      customer: CustomerIdentity.fromJson(
        (data['customer'] as Map).cast<String, dynamic>(),
      ),
      token: data['token'].toString(),
      expiresAt: data['expiresAt'].toString(),
    );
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
    final data = (res['data'] as Map).cast<String, dynamic>();
    return CustomerAuthResult(
      customer: CustomerIdentity.fromJson(
        (data['customer'] as Map).cast<String, dynamic>(),
      ),
      token: data['token'].toString(),
      expiresAt: data['expiresAt'].toString(),
    );
  }

  Future<CustomerIdentity> me(String token) async {
    final res = await _api.get('/customer-auth/me', token: token);
    final data = (res['data'] as Map).cast<String, dynamic>();
    return CustomerIdentity.fromJson(data);
  }

  Future<void> logout(String token) async {
    await _api.post('/customer-auth/logout', token: token);
  }
}
