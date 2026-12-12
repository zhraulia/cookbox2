import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../config/api_config.dart';
import 'token_storage.dart';

/// Exception standar saat request ke API gagal (HTTP error atau jaringan).
class ApiException implements Exception {
  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
  });

  /// Kode status HTTP (0 jika gagal karena koneksi jaringan).
  final int statusCode;

  /// Kode error dari kontrak API (misal: VALIDATION_ERROR, UNAUTHORIZED).
  final String code;

  /// Pesan error yang siap ditampilkan ke pengguna.
  final String message;

  /// Bernilai true jika kegagalan berasal dari jaringan/server tidak terjangkau.
  bool get isNetworkError => statusCode == 0;

  @override
  String toString() => message;
}

/// Service HTTP stateless bersama untuk seluruh modul CookBox.
class ApiClient {
  ApiClient({
    required this._tokenStorage,
    required this._httpClient,
    String? baseUrl,
  }) : _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final TokenStorage _tokenStorage;
  final http.Client _httpClient;
  final String _baseUrl;

  static const _timeout = Duration(seconds: 15);

  Future<dynamic> get(String path) => _send('GET', path);

  Future<dynamic> post(String path, {Map<String, dynamic>? body}) =>
      _send('POST', path, body: body);

  Future<dynamic> put(String path, {Map<String, dynamic>? body}) =>
      _send('PUT', path, body: body);

  Future<dynamic> patch(String path, {Map<String, dynamic>? body}) =>
      _send('PATCH', path, body: body);

  Future<dynamic> delete(String path, {Map<String, dynamic>? body}) =>
      _send('DELETE', path, body: body);

  /// Mengirim request `multipart/form-data` (misalnya unggah foto ulasan)
  /// menggunakan byte memori agar kompatibel di HP Android/iOS dan Web Chrome.
  Future<dynamic> sendMultipart(
    String method,
    String path, {
    required Map<String, String> fields,
    String? fileFieldName,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final request = http.MultipartRequest(method, uri);
    request.headers['Accept'] = 'application/json';

    final token = await _tokenStorage.readToken();
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.fields.addAll(fields);
    if (fileFieldName != null && fileBytes != null && fileName != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          fileFieldName,
          fileBytes,
          filename: fileName,
        ),
      );
    }

    final http.Response response;
    try {
      final streamed = await _httpClient.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        code: 'NETWORK_ERROR',
        message: 'Koneksi ke server habis waktu. Coba lagi.',
      );
    } on SocketException {
      throw const ApiException(
        statusCode: 0,
        code: 'NETWORK_ERROR',
        message:
            'Tidak dapat terhubung ke server. Pastikan server menyala dan koneksi lancar.',
      );
    } on http.ClientException {
      throw const ApiException(
        statusCode: 0,
        code: 'NETWORK_ERROR',
        message:
            'Tidak dapat terhubung ke server. Pastikan server menyala dan koneksi lancar.',
      );
    }

    return _decodeResponse(response);
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    final token = await _tokenStorage.readToken();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    final encodedBody = body != null ? jsonEncode(body) : null;
    final http.Response response;

    try {
      switch (method) {
        case 'GET':
          response = await _httpClient
              .get(uri, headers: headers)
              .timeout(_timeout);
        case 'POST':
          response = await _httpClient
              .post(uri, headers: headers, body: encodedBody)
              .timeout(_timeout);
        case 'PUT':
          response = await _httpClient
              .put(uri, headers: headers, body: encodedBody)
              .timeout(_timeout);
        case 'PATCH':
          response = await _httpClient
              .patch(uri, headers: headers, body: encodedBody)
              .timeout(_timeout);
        case 'DELETE':
          response = await _httpClient
              .delete(uri, headers: headers, body: encodedBody)
              .timeout(_timeout);
        default:
          throw ApiException(
            statusCode: 0,
            code: 'UNSUPPORTED_METHOD',
            message: 'Metode HTTP $method tidak didukung.',
          );
      }
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        code: 'NETWORK_ERROR',
        message: 'Koneksi ke server habis waktu. Coba lagi.',
      );
    } on SocketException {
      throw const ApiException(
        statusCode: 0,
        code: 'NETWORK_ERROR',
        message:
            'Tidak dapat terhubung ke server. Pastikan server menyala dan koneksi lancar.',
      );
    } on http.ClientException {
      throw const ApiException(
        statusCode: 0,
        code: 'NETWORK_ERROR',
        message:
            'Tidak dapat terhubung ke server. Pastikan server menyala dan koneksi lancar.',
      );
    }

    return _decodeResponse(response);
  }

  dynamic _decodeResponse(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _parseErrorResponse(response);
    }

    if (response.body.isEmpty) return null;
    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Format respons server tidak valid.',
      );
    }
  }

  ApiException _parseErrorResponse(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final error = decoded['error'];
        if (error is Map<String, dynamic>) {
          final code = error['code']?.toString() ?? 'UNKNOWN_ERROR';
          final message =
              error['message']?.toString() ??
              'Terjadi kesalahan pada server (${response.statusCode}).';
          return ApiException(
            statusCode: response.statusCode,
            code: code,
            message: message,
          );
        }
      }
    } on FormatException {
      // Abaikan jika body error bukan JSON valid.
    }

    return ApiException(
      statusCode: response.statusCode,
      code: 'HTTP_${response.statusCode}',
      message: 'Terjadi kesalahan pada server (${response.statusCode}).',
    );
  }
}
