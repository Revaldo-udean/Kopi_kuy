import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'HTTP $statusCode: $message';
}

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  String get baseUrl => const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'https://api.dayathree.my.id/api/v1',
      );

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalized = path.startsWith('/') ? path : '/$path';
    final cleanBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final parsed = Uri.parse('$cleanBase$normalized');
    if (query == null || query.isEmpty) return parsed;
    return parsed.replace(queryParameters: {
      ...parsed.queryParameters,
      ...query,
    });
  }

  Future<Map<String, dynamic>> get(
    String path, {
    String? token,
    Map<String, String>? query,
  }) async {
    final response = await _client
        .get(
          _uri(path, query),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 15));

    return _decode(response);
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? token,
    Map<String, String>? extraHeaders,
  }) async {
    final response = await _client
        .post(
          _uri(path),
          headers: _headers(token, extraHeaders: extraHeaders),
          body: jsonEncode(body ?? <String, dynamic>{}),
        )
        .timeout(const Duration(seconds: 15));

    return _decode(response);
  }

  Map<String, String> _headers(
    String? token, {
    Map<String, String>? extraHeaders,
  }) =>
      {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
        if (extraHeaders != null) ...extraHeaders,
      };

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> payload;

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        payload = decoded;
      } else {
        payload = <String, dynamic>{'data': decoded};
      }
    } catch (_) {
      payload = <String, dynamic>{
        'message': response.body.isNotEmpty
            ? response.body
            : 'Respons server tidak valid',
      };
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final msg = payload['message'] ??
          payload['error'] ??
          'HTTP ${response.statusCode}';
      throw ApiException(response.statusCode, msg.toString());
    }

    return payload;
  }

  void close() {
    _client.close();
  }
}
