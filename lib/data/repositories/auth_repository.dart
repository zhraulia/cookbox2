import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart';

import '../../domain/models/auth_user.dart';
import '../services/auth_api_service.dart';
import '../services/device_api_service.dart';
import '../services/token_storage.dart';

/// Repository Single Source of Truth untuk sesi autentikasi dan pendaftaran
/// perangkat FCM (menggabungkan [AuthApiService], [TokenStorage], dan
/// [DeviceApiService]).
class AuthRepository {
  AuthRepository({
    required this._authApiService,
    required this._tokenStorage,
    required this._deviceApiService,
  });

  final AuthApiService _authApiService;
  final TokenStorage _tokenStorage;
  final DeviceApiService _deviceApiService;

  AuthUser? _currentUser;
  String? _fid;
  String? _registeredFid;
  bool _syncBusy = false;

  /// Pengguna yang sedang terautentikasi, atau `null` jika belum login.
  AuthUser? get currentUser => _currentUser;

  /// FID terbaru yang diterima dari FCM.
  String? get currentFid => _fid;

  /// Memeriksa apakah token JWT tersimpan di perangkat.
  Future<String?> readStoredToken() => _tokenStorage.readToken();

  /// Memulihkan sesi pengguna dari `GET /auth/me`.
  Future<AuthUser> fetchCurrentUser() async {
    final dto = await _authApiService.me();
    final user = dto.toDomain();
    _currentUser = user;
    unawaited(syncDevice());
    return user;
  }

  /// Menetapkan pengguna aktif secara lokal (misalnya saat pemulihan sesi/testing).
  void setCurrentUser(AuthUser? user) {
    _currentUser = user;
    if (user != null) {
      unawaited(syncDevice());
    }
  }

  /// Login ke `POST /auth/login`, menyimpan token, lalu menyinkronkan perangkat.
  Future<AuthResult> login({
    required String phoneNumber,
    required String password,
  }) async {
    final dto = await _authApiService.login(
      phoneNumber: phoneNumber,
      password: password,
    );
    await _tokenStorage.saveToken(dto.token);
    final result = dto.toDomain();
    _currentUser = result.user;
    unawaited(syncDevice());
    return result;
  }

  /// Mendaftar akun baru lewat `POST /auth/register`, menyimpan token, lalu sinkron perangkat.
  Future<AuthResult> register({
    required String name,
    required String phoneNumber,
    required String password,
  }) async {
    final dto = await _authApiService.register(
      name: name,
      phoneNumber: phoneNumber,
      password: password,
    );
    await _tokenStorage.saveToken(dto.token);
    final result = dto.toDomain();
    _currentUser = result.user;
    unawaited(syncDevice());
    return result;
  }

  /// Menghapus pendaftaran perangkat, menghapus token lokal, dan membersihkan sesi.
  Future<void> logout() async {
    await unregisterDevice();
    await _tokenStorage.deleteToken();
    _currentUser = null;
  }

  /// Menerima FID baru dari stream FCM dan menyinkronkannya jika user sudah login.
  Future<void> onFidReceived(String fid) async {
    if (fid.isEmpty) return;
    _fid = fid;
    await syncDevice();
  }

  /// Mendaftarkan FID ke `POST /devices` secara best-effort (tidak melempar error).
  Future<void> syncDevice() async {
    try {
      final fid = _fid;
      if (fid == null || fid.isEmpty) return;
      if (_syncBusy || _registeredFid == fid) return;

      final token = await _tokenStorage.readToken();
      if (token == null || token.isEmpty) return;

      _syncBusy = true;
      try {
        await _deviceApiService.registerDevice(
          deviceId: fid,
          platform: _detectPlatform(),
        );
        _registeredFid = fid;
      } finally {
        _syncBusy = false;
      }
    } catch (e) {
      debugPrint('[Device] Gagal mendaftarkan perangkat: $e');
    }
  }

  /// Menghapus FID dari `DELETE /devices/{fid}` secara best-effort saat logout.
  Future<void> unregisterDevice() async {
    try {
      final fid = _fid;
      if (fid == null || fid.isEmpty) {
        _registeredFid = null;
        return;
      }
      try {
        await _deviceApiService.unregisterDevice(fid);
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
