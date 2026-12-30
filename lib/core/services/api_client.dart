import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalized = path.startsWith('/') ? path : '/$path';
    const base = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://127.0.0.1:3000/api/v1');
    final cleanBase = base.endsWith('/') ? base.substring(0, base.length - 1) : base;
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
          headers:   <Map<String, String>> _headers(
    String? token, {
    <Map<String, String>>? extraHeaders,
  }) => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
        if (extraHeaders != null) ...extraHeaders,
      };

_decode(response);
  }

  Future<Map<String, dynamic>> post(
    String path, {
    
    
    Map<String, dynamic>? body,
    String? token,
    Map<String, String>? extraHeaders,
    Map<String, String>? extraHeaders,
    Map<String, String>? extraHeaders,
    <Map<String, String>>? extraHeaders,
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
  }) => {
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
        'message': response.body.isNotEmpty ? response.body : 'Respons server tidak valid',
      };
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final msg = payload['message'] ?? payload['error'] ?? 'HTTP ${response.statusCode}';
      throw Exception(msg.toString());
    }

    return payload;
  }

  void close() {
    _client.close();
  }
}
