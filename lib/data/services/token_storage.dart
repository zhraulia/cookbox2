import 'package:shared_preferences/shared_preferences.dart';

/// Service stateless untuk penyimpanan lokal token JWT memakai SharedPreferences.
class TokenStorage {
  const TokenStorage();

  static const _tokenKey = 'cookbox_auth_token';

  /// Menyimpan token JWT ke perangkat.
  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  /// Membaca token JWT yang tersimpan, atau null jika belum ada.
  Future<String?> readToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) return null;
    return token;
  }

  /// Menghapus token JWT dari perangkat (saat logout atau token tidak sah).
  Future<void> deleteToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }
}
