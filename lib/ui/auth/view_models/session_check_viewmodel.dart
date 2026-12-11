import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../domain/models/auth_user.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// Status hasil pemeriksaan sesi awal aplikasi.
enum SessionCheckOutcome { authenticated, unauthenticated, error }

/// ViewModel untuk layar pembuka [SessionCheckScreen].
class SessionCheckViewModel extends ChangeNotifier {
  SessionCheckViewModel({required this._authRepository}) {
    checkSessionCommand = Command0<SessionCheckOutcome>(_checkSession);
  }

  final AuthRepository _authRepository;

  late final Command0<SessionCheckOutcome> checkSessionCommand;

  SessionCheckOutcome? _outcome;
  AuthUser? _authenticatedUser;
  String? _errorMessage;

  bool get isLoading => checkSessionCommand.running || _outcome == null;
  SessionCheckOutcome? get outcome => _outcome;
  AuthUser? get authenticatedUser => _authenticatedUser;
  String? get errorMessage => _errorMessage;

  Future<Result<SessionCheckOutcome>> _checkSession() async {
    _outcome = null;
    _errorMessage = null;
    notifyListeners();

    try {
      final token = await _authRepository.readStoredToken();
      if (token == null || token.isEmpty) {
        _outcome = SessionCheckOutcome.unauthenticated;
        return const Result.ok(SessionCheckOutcome.unauthenticated);
      }

      final user = await _authRepository.fetchCurrentUser();
      _authenticatedUser = user;
      _outcome = SessionCheckOutcome.authenticated;
      return const Result.ok(SessionCheckOutcome.authenticated);
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _authRepository.logout();
        _outcome = SessionCheckOutcome.unauthenticated;
        return const Result.ok(SessionCheckOutcome.unauthenticated);
      }
      _outcome = SessionCheckOutcome.error;
      _errorMessage = e.message;
      return Result.error(e);
    } catch (_) {
      _outcome = SessionCheckOutcome.error;
      _errorMessage = 'Gagal memeriksa sesi. Periksa koneksi lalu coba lagi.';
      return Result.error(Exception(_errorMessage));
    } finally {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    checkSessionCommand.dispose();
    super.dispose();
  }
}
