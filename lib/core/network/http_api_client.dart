import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../errors/app_failure.dart';
import 'api_client.dart';

class HttpApiClient implements ApiClient {
  const HttpApiClient({this._client, this.baseUrl = AppConfig.apiBaseUrl});

  final http.Client? _client;
  final String baseUrl;

  Uri resolve(String path) => Uri.parse(baseUrl).resolve(path);

  @override
  Future<Object?> get(String path) => request('GET', path);

  @override
  Future<Object?> post(String path, {Map<String, Object?> body = const {}}) =>
      request('POST', path, body: body);

  Future<Object?> request(
    String method,
    String path, {
    String? token,
    Map<String, Object?>? body,
  }) {
    final request = http.Request(method, resolve(path));
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _send(request, token);
  }

  Future<Object?> upload(
    String path, {
    required String token,
    required String field,
    required String filename,
    required String contentType,
    required List<int> bytes,
    String method = 'POST',
    Map<String, String> fields = const {},
  }) {
    final request = http.MultipartRequest(method, resolve(path))
      ..fields.addAll(fields)
      ..files.add(
        http.MultipartFile.fromBytes(
          field,
          bytes,
          filename: filename,
          contentType: http.MediaType.parse(contentType),
        ),
      );
    return _send(request, token);
  }

  Future<Object?> _send(http.BaseRequest request, String? token) async {
    request.headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Token $token';
    final client = _client ?? http.Client();
    try {
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 20));
      final status = response.statusCode;
      final success = status >= 200 && status < 300;
      Object? data;
      if (response.bodyBytes.isNotEmpty) {
        try {
          data = jsonDecode(utf8.decode(response.bodyBytes));
        } on FormatException {
          if (success) throw const AppFailure('Respons server tidak valid.');
        }
      }
      if (success) return data;
      final errors = <String, String>{};
      if (data is Map<String, dynamic>) {
        for (final MapEntry(:key, :value) in data.entries) {
          if (value is String) errors[key] = value;
          if (value is List && value.isNotEmpty) {
            errors[key] = value.join('\n');
          }
        }
      }
      throw AppFailure(
        errors['detail'] ??
            errors['error'] ??
            errors['non_field_errors'] ??
            (status == 400 && errors.isNotEmpty
                ? 'Periksa kembali isian formulir.'
                : 'Permintaan gagal (HTTP $status).'),
        statusCode: status,
        fieldErrors: errors,
      );
    } on TimeoutException {
      throw const AppFailure('Server terlalu lama merespons.');
    } on http.ClientException {
      throw const AppFailure('Tidak dapat terhubung ke server.');
    } finally {
      if (_client == null) client.close();
    }
  }
}
