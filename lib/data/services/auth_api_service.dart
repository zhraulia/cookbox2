import '../model/auth_api_model.dart';
import 'api_client.dart';

/// Service stateless untuk komunikasi HTTP endpoint Auth (`/auth/*`).
class AuthApiService {
  const AuthApiService({required this._apiClient});

  final ApiClient _apiClient;

  /// Mendaftarkan akun baru lewat `POST /auth/register`.
  Future<AuthResponseApiModel> register({
    required String name,
    required String phoneNumber,
    required String password,
  }) async {
    final request = RegisterRequestApiModel(
      name: name,
      phoneNumber: phoneNumber,
      password: password,
    );
    final data = await _apiClient.post(
      '/auth/register',
      body: request.toJson(),
    );
    return _parseAuthResponse(data);
  }

  /// Masuk dengan nomor HP dan password lewat `POST /auth/login`.
  Future<AuthResponseApiModel> login({
    required String phoneNumber,
    required String password,
  }) async {
    final request = LoginRequestApiModel(
      phoneNumber: phoneNumber,
      password: password,
    );
    final data = await _apiClient.post(
      '/auth/login',
      body: request.toJson(),
    );
    return _parseAuthResponse(data);
  }

  /// Mengambil profil pengguna aktif dari `GET /auth/me`.
  Future<AuthUserApiModel> me() async {
    final data = await _apiClient.get('/auth/me');
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Format respons server tidak valid.',
      );
    }
    return AuthUserApiModel.fromJson(data);
  }

  AuthResponseApiModel _parseAuthResponse(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Format respons server tidak valid.',
      );
    }
    try {
      return AuthResponseApiModel.fromJson(data);
    } on FormatException catch (e) {
      throw ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: e.message,
      );
    }
  }
}
