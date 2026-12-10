import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart';

import '../data/api_client.dart';
import '../data/auth_service.dart';
import '../models/auth_user.dart';
import '../services/device_registration_service.dart';

/// Provider untuk mengelola state autentikasi (login, register, dan sesi user).
class LoginProvider extends ChangeNotifier {
  LoginProvider({AuthService? authService})
    : _authService = authService ?? AuthService();

  final AuthService _authService;

  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;
  AuthUser? _currentUser;

  bool get isLoading => _isLoading;
  bool get obscurePassword => _obscurePassword;
  String? get errorMessage => _errorMessage;
  AuthUser? get currentUser => _currentUser;

  void togglePasswordVisibility() {
    _obscurePassword = !_obscurePassword;
    notifyListeners();
  }

  /// Menghapus pesan error saat pengguna memperbaiki input atau pindah layar.
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  /// Menyimpan data user hasil pemulihan sesi (`GET /auth/me`).
  void setUser(AuthUser user) {
    _currentUser = user;
    unawaited(DeviceRegistrationService.instance.sync());
    notifyListeners();
  }

  /// Login sungguhan ke `POST /auth/login` dan menyimpan token + data user.
  Future<bool> login({required String phone, required String password}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.login(
        phoneNumber: phone,
        password: password,
      );
      _currentUser = result.user;
      unawaited(DeviceRegistrationService.instance.sync());
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat masuk. Coba lagi.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Registrasi akun baru ke `POST /auth/register` lalu menyimpan token + user.
  Future<bool> register({
    required String name,
    required String phone,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.register(
        name: name,
        phoneNumber: phone,
        password: password,
      );
      _currentUser = result.user;
      unawaited(DeviceRegistrationService.instance.sync());
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat mendaftar. Coba lagi.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menghapus pendaftaran perangkat di server, token perangkat, dan data user saat logout.
  Future<void> logout() async {
    await DeviceRegistrationService.instance.unregister();
    await _authService.logout();
    _currentUser = null;
    _errorMessage = null;
    notifyListeners();
  }
}
