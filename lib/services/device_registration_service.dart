import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/api_client.dart';
import '../data/token_storage.dart';

/// Mengelola pendaftaran dan penghapusan Firebase Installation ID (FID)
/// perangkat ke backend (`/devices`) sesuai sesi login pengguna.
class DeviceRegistrationService {
  DeviceRegistrationService._({
    ApiClient? apiClient,
    TokenStorage? tokenStorage,
  }) : _tokenStorage = tokenStorage ?? TokenStorage(),
       _apiClient =
           apiClient ??
           ApiClient(tokenStorage: tokenStorage ?? TokenStorage());

  /// Konstruktor khusus pengujian agar `ApiClient` dan `TokenStorage` dapat diganti.
  @visibleForTesting
  factory DeviceRegistrationService.forTest({
    ApiClient? apiClient,
    TokenStorage? tokenStorage,
  }) {
    return DeviceRegistrationService._(
      apiClient: apiClient,
      tokenStorage: tokenStorage,
    );
  }

  /// Instance singleton yang dipakai bersama di seluruh aplikasi.
  static final DeviceRegistrationService instance =
      DeviceRegistrationService._();

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  String? _fid;
  String? _registeredFid;
  bool _busy = false;

  /// Dipanggil saat FCM memberikan FID baru lewat stream `onRegistered`.
  Future<void> onFidReceived(String fid) async {
    if (fid.isEmpty) return;
    _fid = fid;
    await sync();
  }

  /// Mendaftarkan FID ke `POST /devices` bila pengguna sudah login dan FID
  /// belum terdaftar untuk sesi saat ini. Tidak pernah melempar error.
  Future<void> sync() async {
    try {
      final fid = _fid;
      if (fid == null || fid.isEmpty) return;
      if (_busy || _registeredFid == fid) return;

      final token = await _tokenStorage.readToken();
      if (token == null || token.isEmpty) return;

      _busy = true;
      try {
        await _apiClient.post(
          '/devices',
          body: {
            'deviceId': fid,
            'platform': _detectPlatform(),
          },
        );
        _registeredFid = fid;
      } finally {
        _busy = false;
      }
    } catch (e) {
      // Jangan lempar error; biarkan _registeredFid kosong agar dicoba lagi nanti.
      debugPrint('[Device] Gagal mendaftarkan perangkat: $e');
    }
  }

  /// Menghapus FID dari `DELETE /devices/{fid}` sebelum token dihapus saat logout.
  /// Dibatasi timeout 3 detik dan tidak pernah melempar error.
  Future<void> unregister() async {
    try {
      final fid = _fid;
      if (fid == null || fid.isEmpty) {
        _registeredFid = null;
        return;
      }

      try {
        await _apiClient
            .delete('/devices/${Uri.encodeComponent(fid)}')
            .timeout(const Duration(seconds: 3));
      } finally {
        _registeredFid = null;
      }
    } catch (e) {
      debugPrint('[Device] Gagal menghapus perangkat saat logout: $e');
    }
  }

  String _detectPlatform() {
    if (kIsWeb) return 'web';
    if (defaultTargetPlatform == TargetPlatform.iOS) return 'ios';
    return 'android';
  }
}
