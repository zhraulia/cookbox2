import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/cart_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../domain/models/auth_user.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// Input perintah login.
typedef LoginParams = ({String phone, String password});

/// Input perintah registrasi.
typedef RegisterParams = ({String name, String phone, String password});

/// ViewModel untuk mengelola state autentikasi (login, register, logout, dan sesi aktif).
class LoginViewModel extends ChangeNotifier {
  LoginViewModel({
    required this._authRepository,
    required this._cartRepository,
  }) {
    loginCommand = Command1<AuthUser, LoginParams>(_login);
    registerCommand = Command1<AuthUser, RegisterParams>(_register);
    logoutCommand = Command0<void>(_logout);
  }

  final AuthRepository _authRepository;
  final CartRepository _cartRepository;

  late final Command1<AuthUser, LoginParams> loginCommand;
  late final Command1<AuthUser, RegisterParams> registerCommand;
  late final Command0<void> logoutCommand;

  bool _obscurePassword = true;
  String? _errorMessage;

  bool get isLoading =>
      loginCommand.running || registerCommand.running || logoutCommand.running;
  bool get obscurePassword => _obscurePassword;
  String? get errorMessage => _errorMessage;
  AuthUser? get currentUser => _authRepository.currentUser;

  void togglePasswordVisibility() {
    _obscurePassword = !_obscurePassword;
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  void setUser(AuthUser user) {
    _authRepository.setCurrentUser(user);
    notifyListeners();
  }

  Future<bool> login({required String phone, required String password}) async {
    await loginCommand.execute((phone: phone, password: password));
    return loginCommand.completed;
  }

  Future<bool> register({
    required String name,
    required String phone,
    required String password,
  }) async {
    await registerCommand.execute((
      name: name,
      phone: phone,
      password: password,
    ));
    return registerCommand.completed;
  }

  Future<void> logout() async {
    await logoutCommand.execute();
  }

  Future<Result<AuthUser>> _login(LoginParams params) async {
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _authRepository.login(
        phoneNumber: params.phone,
        password: params.password,
      );
      return Result.ok(result.user);
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return Result.error(e);
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat masuk. Coba lagi.';
      return Result.error(Exception(_errorMessage));
    } finally {
      notifyListeners();
    }
  }

  Future<Result<AuthUser>> _register(RegisterParams params) async {
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _authRepository.register(
        name: params.name,
        phoneNumber: params.phone,
        password: params.password,
      );
      return Result.ok(result.user);
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return Result.error(e);
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat mendaftar. Coba lagi.';
      return Result.error(Exception(_errorMessage));
    } finally {
      notifyListeners();
    }
  }

  Future<Result<void>> _logout() async {
    try {
      await _authRepository.logout();
      _errorMessage = null;
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    } finally {
      _cartRepository.clear();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    loginCommand.dispose();
    registerCommand.dispose();
    logoutCommand.dispose();
    super.dispose();
  }
}
