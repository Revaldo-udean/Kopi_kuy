import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiClient {
  ApiClient({
    http.Client? client,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        baseUrl = baseUrl ?? defaultBaseUrl;

  static const defaultBaseUrl = String.fromEnvironment(
    'DAYATHREE_API_BASE_URL',
    defaultValue: 'http://127.0.0.1:3100/api/v1',
  );

  final http.Client _client;
  final String baseUrl;

  Uri _uri(String path) {
    final cleanBase = baseUrl.replaceAll(RegExp(r'/$'), '');
    final cleanPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$cleanBase$cleanPath');
  }

  Future<Map<String, dynamic>> get(
    String path, {
    String? token,
  }) async {
    final response = await _client
        .get(
          _uri(path),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 15));

    return _decode(response);
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final response = await _client
        .post(
          _uri(path),
          headers: _headers(token),
          body: jsonEncode(body ?? <String, dynamic>{}),
        )
        .timeout(const Duration(seconds: 15));

    return _decode(response);
  }

  Map<String, String> _headers(String? token) => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> payload;

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid response');
      }
      payload = decoded;
    } on FormatException {
      throw ApiException(
        response.statusCode,
        'Invalid server response',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        response.statusCode,
        payload['message'] is String
            ? payload['message'] as String
            : 'Request failed',
      );
    }

    return payload;
  }

  void close() => _client.close();
}
