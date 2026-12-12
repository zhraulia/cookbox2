import 'package:flutter/foundation.dart';

/// Konfigurasi URL dasar untuk dua backend CookBox:
/// - [baseUrl] (`API_BASE_URL`): API Aplikasi (port default `8080`, auth,
///   pesanan, notifikasi).
/// - [platformBaseUrl] (`PLATFORM_BASE_URL`): API Platform UMKM (port default
///   `8081`, katalog menu & UMKM).
///
/// Nilai bisa diisi lewat `--dart-define` saat `flutter run` atau `flutter build`:
///
/// 1. Emulator Android / Web tanpa define (memakai alamat bawaan):
///    `flutter run`
///
/// 2. HP asli lewat WiFi (ganti `192.168.1.5` dengan IP laptop masing-masing):
///    `flutter run --dart-define=API_BASE_URL=http://192.168.1.5:8080 --dart-define=PLATFORM_BASE_URL=http://192.168.1.5:8081`
///
/// 3. Alamat atau port lain (misalnya server masih di port `8082`):
///    `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8082 --dart-define=PLATFORM_BASE_URL=http://10.0.2.2:8081`
class ApiConfig {
  ApiConfig._();

  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _envPlatformBaseUrl = String.fromEnvironment(
    'PLATFORM_BASE_URL',
  );

  /// Base URL API Aplikasi (`cookbox_api`, default port `8080`).
  static String get baseUrl => _resolveUrl(
    defined: _envApiBaseUrl,
    webDefault: 'http://localhost:8080',
    deviceDefault: 'http://10.0.2.2:8080',
  );

  /// Base URL API Platform UMKM (`umkm_platform_api`, default port `8081`).
  static String get platformBaseUrl => _resolveUrl(
    defined: _envPlatformBaseUrl,
    webDefault: 'http://localhost:8081',
    deviceDefault: 'http://10.0.2.2:8081',
  );

  /// Mengubah path media relatif dari server (contoh `/uploads/reviews/...`)
  /// menjadi URL lengkap berbasis [baseUrl]. URL absolut dikembalikan utuh.
  static String? resolveMediaUrl(String? rawUrl) {
    final trimmed = rawUrl?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final normalizedPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$baseUrl$normalizedPath';
  }

  /// Memilih nilai `--dart-define` jika ada, atau fallback ke default platform,
  /// lalu membuang garis miring di akhir agar penggabungan path tetap bersih.
  static String _resolveUrl({
    required String defined,
    required String webDefault,
    required String deviceDefault,
  }) {
    final trimmed = defined.trim();
    final raw = trimmed.isNotEmpty
        ? trimmed
        : (kIsWeb ? webDefault : deviceDefault);
    return raw.replaceAll(RegExp(r'/+$'), '');
  }
}
