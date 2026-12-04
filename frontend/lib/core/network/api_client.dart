import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/app_config.dart';
import 'api_exception.dart';
import 'http_client_factory.dart';

class ApiEnvelope {
  const ApiEnvelope({required this.data, this.meta});

  final dynamic data;
  final Map<String, dynamic>? meta;
}

class ApiClient {
  ApiClient({
    http.Client? client,
    this.baseUrl,
    this.timeout = const Duration(seconds: 15),
    this.onUnauthorized,
  }) : _client = client ?? createHttpClient();

  final http.Client _client;
  final String? baseUrl;
  final Duration timeout;
  String? csrfToken;
  void Function()? onUnauthorized;

  Future<ApiEnvelope> get(String path, {Map<String, dynamic>? query}) {
    return _send('GET', path, query: query);
  }

  Future<ApiEnvelope> post(String path, {Object? body}) {
    return _send('POST', path, body: body);
  }

  Future<ApiEnvelope> put(String path, {Object? body}) {
    return _send('PUT', path, body: body);
  }

  Future<ApiEnvelope> delete(String path) {
    return _send('DELETE', path);
  }

  /// Sends a single binary file as `multipart/form-data`.
  ///
  /// Used by the product image endpoints. No admin credential is ever added
  /// here: Flutter Web must not carry the backend `X-Admin-Key`.
  Future<ApiEnvelope> putMultipart(
    String path, {
    required String field,
    required List<int> bytes,
    required String filename,
    required String contentType,
  }) async {
    final uri = _resolveUri(path, null);
    final mediaType = MediaType.parse(contentType);
    final request = http.MultipartRequest('PUT', uri)
      ..headers['Accept'] = 'application/json'
      ..files.add(
        http.MultipartFile.fromBytes(
          field,
          bytes,
          filename: filename,
          contentType: mediaType,
        ),
      );
    final token = csrfToken;
    if (token != null && token.isNotEmpty) {
      request.headers['X-CSRF-Token'] = token;
    }

    try {
      final streamed = await _client.send(request).timeout(timeout);
      final response = await http.Response.fromStream(streamed);
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException.timeout();
    } on http.ClientException {
      throw ApiException.network();
    } on FormatException {
      throw ApiException.invalidResponse();
    } catch (_) {
      throw ApiException.network();
    }
  }

  Future<ApiEnvelope> _send(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Object? body,
  }) async {
    final uri = _resolveUri(path, query);
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json; charset=utf-8',
      if (method != 'GET' && csrfToken != null && csrfToken!.isNotEmpty)
        'X-CSRF-Token': csrfToken!,
    };

    try {
      final request = switch (method) {
        'GET' => _client.get(uri, headers: headers),
        'POST' => _client.post(uri, headers: headers, body: jsonEncode(body)),
        'PUT' => _client.put(uri, headers: headers, body: jsonEncode(body)),
        'DELETE' => _client.delete(uri, headers: headers),
        _ => throw ArgumentError('Unsupported HTTP method: $method'),
      };
      final response = await request.timeout(timeout);
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException.timeout();
    } on http.ClientException {
      throw ApiException.network();
    } on FormatException {
      throw ApiException.invalidResponse();
    } catch (_) {
      throw ApiException.network();
    }
  }

  ApiEnvelope _handleResponse(http.Response response) {
    final decodedBody = _decodeBody(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final exception = ApiException.fromResponse(
        response.statusCode,
        decodedBody,
      );
      if (response.statusCode == 401 && exception.code == 'AUTH_REQUIRED') {
        csrfToken = null;
        onUnauthorized?.call();
      }
      throw exception;
    }

    if (decodedBody == null) {
      return const ApiEnvelope(data: null);
    }

    return ApiEnvelope(
      data: decodedBody['data'],
      meta: decodedBody['meta'] is Map
          ? Map<String, dynamic>.from(decodedBody['meta'] as Map)
          : null,
    );
  }

  Uri _resolveUri(String path, Map<String, dynamic>? query) {
    return baseUrl == null
        ? AppConfig.endpoint(path, query)
        : _buildOverrideUri(path, query);
  }

  Map<String, dynamic>? _decodeBody(http.Response response) {
    final text = utf8.decode(response.bodyBytes, allowMalformed: true).trim();
    if (text.isEmpty) return null;

    final decoded = jsonDecode(text);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return null;
  }

  Uri _buildOverrideUri(String path, Map<String, dynamic>? query) {
    final base = baseUrl!.replaceFirst(RegExp(r'/+$'), '');
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$base$normalizedPath');
    if (query == null || query.isEmpty) return uri;

    final parameters = <String, String>{};
    query.forEach((key, value) {
      if (value == null) return;
      final text = value.toString().trim();
      if (text.isNotEmpty) parameters[key] = text;
    });

    return uri.replace(queryParameters: parameters.isEmpty ? null : parameters);
  }

  void close() {
    _client.close();
  }
}
