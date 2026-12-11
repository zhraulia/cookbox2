import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../routing/app_routes.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/login_viewmodel.dart';
import '../view_models/session_check_viewmodel.dart';

/// Layar pembuka untuk memeriksa sesi token tersimpan melalui [SessionCheckViewModel].
class SessionCheckScreen extends StatefulWidget {
  const SessionCheckScreen({super.key});

  @override
  State<SessionCheckScreen> createState() => _SessionCheckScreenState();
}

class _SessionCheckScreenState extends State<SessionCheckScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _runSessionCheck());
  }

  Future<void> _runSessionCheck() async {
    final viewModel = context.read<SessionCheckViewModel>();
    await viewModel.checkSessionCommand.execute();
    if (!mounted) return;

    switch (viewModel.outcome) {
      case SessionCheckOutcome.authenticated:
        final user = viewModel.authenticatedUser;
        if (user != null) {
          context.read<LoginViewModel>().setUser(user);
        }
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
      case SessionCheckOutcome.unauthenticated:
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
      case SessionCheckOutcome.error:
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SessionCheckViewModel>();
    return Scaffold(
      body: SafeArea(
        child: viewModel.isLoading
            ? const LoadingView(message: 'Memeriksa sesi...')
            : ErrorView(
                message: viewModel.errorMessage ?? 'Terjadi kesalahan.',
                onRetry: _runSessionCheck,
              ),
      ),
    );
  }
}
