import 'package:flutter/foundation.dart';

/// Konfigurasi URL dasar backend CookBox API.
class ApiConfig {
  ApiConfig._();

  /// Base URL berbeda untuk web (Chrome) dan emulator Android.
  static String get baseUrl =>
      kIsWeb ? 'http://localhost:8082' : 'http://10.0.2.2:8082';
}
