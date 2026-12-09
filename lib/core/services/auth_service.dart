import 'api_client.dart';

class StaffIdentity {
  const StaffIdentity({
    required this.userId,
    required this.email,
    required this.fullName,
    required this.roles,
  });

  final String userId;
  final String email;
  final String fullName;
  final List<String> roles;

  factory StaffIdentity.fromJson(Map<String, dynamic> json) {
    final roles = json['roles'];

    if (roles is! List || !roles.every((role) => role is String)) {
      throw const FormatException('Invalid staff roles');
    }

    return StaffIdentity(
      userId: json['userId'] as String,
      email: json['email'] as String,
      fullName: json['fullName'] as String,
      roles: List<String>.from(roles),
    );
  }

  bool hasRole(String role) => roles.contains(role);
}

class StaffSession {
  const StaffSession({
    required this.token,
    required this.expiresAt,
  });

  final String token;
  final DateTime expiresAt;

  factory StaffSession.fromJson(Map<String, dynamic> json) {
    final token = json['token'];
    final expiresAt = json['expiresAt'];

    if (token is! String || !RegExp(r'^[a-f0-9]{64}$').hasMatch(token)) {
      throw const FormatException('Invalid session token');
    }

    if (expiresAt is! String) {
      throw const FormatException('Invalid session expiration');
    }

    final expiry = DateTime.tryParse(expiresAt);

    if (expiry == null) {
      throw const FormatException('Invalid session expiration');
    }

    return StaffSession(
      token: token,
      expiresAt: expiry,
    );
  }

  bool get isExpired => !DateTime.now().isBefore(expiresAt);
}

class AuthService {
  AuthService(this.api);

  final ApiClient api;

  Map<String, dynamic> _data(Map<String, dynamic> response) {
    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid API response');
    }

    return data;
  }

  Future<StaffSession> login({
    required String email,
    required String password,
  }) async {
    final response = await api.post(
      '/auth/login',
      body: {
        'email': email.trim().toLowerCase(),
        'password': password,
      },
    );

    return StaffSession.fromJson(_data(response));
  }

  Future<StaffIdentity> me(String token) async {
    final response = await api.get(
      '/auth/me',
      token: token,
    );

    return StaffIdentity.fromJson(_data(response));
  }

  Future<void> logout(String token) async {
    await api.post(
      '/auth/logout',
      token: token,
    );
  }
}
