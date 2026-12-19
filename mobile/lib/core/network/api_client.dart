import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'api_exception.dart';

/// Thin wrapper around `package:http` that
///  * prefixes the configurable base URL,
///  * adds JSON and bearer-token headers,
///  * applies a timeout, and
///  * converts every failure into an [ApiException].
class ApiClient {
  ApiClient({
    required this._baseUrl,
    http.Client? httpClient,
    this.timeout = AppConfig.requestTimeout,
  }) : _http = httpClient ?? http.Client();

  final String Function() _baseUrl;
  final http.Client _http;
  final Duration timeout;

  /// JWT used for authenticated requests; set by the auth repository.
  String? token;

  Uri uri(String path, [Map<String, String>? query]) {
    final base = _baseUrl().replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$base$path').replace(queryParameters: query);
  }

  Future<dynamic> get(String path, {Map<String, String>? query, Duration? timeout}) =>
      _send('GET', path, query: query, timeout: timeout);
  Future<dynamic> post(String path, Object body) => _send('POST', path, body: body);
  Future<dynamic> put(String path, Object body, {Map<String, String>? query}) =>
      _send('PUT', path, body: body, query: query);
  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
    Duration? timeout,
  }) async {
    final request = http.Request(method, uri(path, query))
      ..headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      final streamed = await _http.send(request).timeout(timeout ?? this.timeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw ApiException(ApiErrorType.timeout, 'Request timed out');
    } on http.ClientException catch (e) {
      throw ApiException(ApiErrorType.network, 'Network error: ${e.message}');
    } on ArgumentError catch (e) {
      throw ApiException(ApiErrorType.network, 'Invalid server address: ${e.message}');
    } catch (e) {
      // SocketException / HandshakeException on mobile, XMLHttpRequest errors on web.
      throw ApiException(ApiErrorType.network, 'Network error: $e');
    }
    return _decode(response);
  }

  dynamic _decode(http.Response response) {
    final status = response.statusCode;
    dynamic json;
    if (response.body.isNotEmpty) {
      try {
        json = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        if (status >= 200 && status < 300) {
          throw ApiException(ApiErrorType.invalidResponse, 'Response was not valid JSON', statusCode: status);
        }
      }
    }
    if (status >= 200 && status < 300) return json;

    final error = (json is Map && json['error'] is Map) ? json['error'] as Map : const {};
    final message = (error['message'] as String?) ?? 'Request failed ($status)';
    final rawDetails = error['details'];
    final details = rawDetails is Map ? Map<String, dynamic>.from(rawDetails) : null;
    final fieldErrors = <String, String>{
      if (details != null)
        for (final e in details.entries)
          if (e.value is String) e.key: e.value as String,
    };
    final type = switch (status) {
      400 || 422 => ApiErrorType.validation,
      401 || 403 => ApiErrorType.unauthorized,
      404 => ApiErrorType.notFound,
      409 => ApiErrorType.conflict,
      >= 500 => ApiErrorType.server,
      _ => ApiErrorType.invalidResponse,
    };
    throw ApiException(type, message,
        statusCode: status, code: error['code'] as String?, fieldErrors: fieldErrors, details: details);
  }
}
