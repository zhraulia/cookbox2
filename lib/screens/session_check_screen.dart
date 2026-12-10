import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/api_client.dart';
import '../data/auth_service.dart';
import '../data/token_storage.dart';
import '../providers/login_provider.dart';
import '../routes/app_routes.dart';
import '../widgets/state_views.dart';

/// Layar pembuka untuk memeriksa sesi token tersimpan via `GET /auth/me`.
class SessionCheckScreen extends StatefulWidget {
  const SessionCheckScreen({super.key});

  @override
  State<SessionCheckScreen> createState() => _SessionCheckScreenState();
}

class _SessionCheckScreenState extends State<SessionCheckScreen> {
  final _tokenStorage = TokenStorage();
  final _authService = AuthService();

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token = await _tokenStorage.readToken();
      if (!mounted) return;

      // Tidak ada token -> langsung ke layar Login.
      if (token == null || token.isEmpty) {
        Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.login,
          (_) => false,
        );
        return;
      }

      final user = await _authService.me();
      if (!mounted) return;

      context.read<LoginProvider>().setUser(user);
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.home,
        (_) => false,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        // Token tidak valid atau kedaluwarsa -> hapus token dan ke Login.
        await _authService.logout();
        if (!mounted) return;
        Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.login,
          (_) => false,
        );
        return;
      }
      // Error jaringan atau server mati -> jangan hapus token, tampilkan retry.
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memeriksa sesi. Periksa koneksi lalu coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const LoadingView(message: 'Memeriksa sesi...')
            : ErrorView(
                message: _errorMessage ?? 'Terjadi kesalahan.',
                onRetry: _checkSession,
              ),
      ),
    );
  }
}
