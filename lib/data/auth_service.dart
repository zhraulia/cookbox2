import '../models/auth_user.dart';
import 'api_client.dart';
import 'token_storage.dart';

/// Service autentikasi untuk register, login, cek sesi, dan logout.
class AuthService {
  AuthService({ApiClient? apiClient, TokenStorage? tokenStorage})
    : _tokenStorage = tokenStorage ?? TokenStorage(),
      _apiClient =
          apiClient ??
          ApiClient(tokenStorage: tokenStorage ?? TokenStorage());

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  /// Mendaftarkan akun baru dan menyimpan token JWT ke perangkat.
  Future<AuthResult> register({
    required String name,
    required String phoneNumber,
    required String password,
  }) async {
    final data = await _apiClient.post(
      '/auth/register',
      body: {
        'name': name,
        'phoneNumber': phoneNumber,
        'password': password,
      },
    );
    return _handleAuthResponse(data);
  }

  /// Masuk dengan nomor HP dan password lalu menyimpan token JWT ke perangkat.
  Future<AuthResult> login({
    required String phoneNumber,
    required String password,
  }) async {
    final data = await _apiClient.post(
      '/auth/login',
      body: {
        'phoneNumber': phoneNumber,
        'password': password,
      },
    );
    return _handleAuthResponse(data);
  }

  /// Mengambil profil pengguna aktif dari `GET /auth/me`.
  Future<AuthUser> me() async {
    final data = await _apiClient.get('/auth/me');
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Format respons server tidak valid.',
      );
    }
    return AuthUser.fromJson(data);
  }

  /// Menghapus token dari perangkat saat logout.
  Future<void> logout() => _tokenStorage.deleteToken();

  Future<AuthResult> _handleAuthResponse(dynamic data) async {
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Format respons server tidak valid.',
      );
    }

    final token = data['token']?.toString() ?? '';
    final userRaw = data['user'];
    if (token.isEmpty || userRaw is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Data autentikasi dari server tidak lengkap.',
      );
    }

    await _tokenStorage.saveToken(token);
    return AuthResult(token: token, user: AuthUser.fromJson(userRaw));
  }
}
