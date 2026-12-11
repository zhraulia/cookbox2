import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../routing/app_routes.dart';
import '../../../utils/validators.dart';
import '../../core/themes/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/cookbox_logo.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/login_viewmodel.dart';

/// Layar pendaftaran akun baru pembeli CookBox.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final viewModel = context.read<LoginViewModel>();
    final success = await viewModel.register(
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (!success) {
      return;
    }

    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
  }

  void _goToLogin() {
    context.read<LoginViewModel>().clearError();
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacementNamed(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LoginViewModel>();
    return PopScope(
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: CookBoxLogo()),
                      const SizedBox(height: 36),
                      Text(
                        'Daftar Akun CookBox',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Buat akun untuk mulai memesan paket bahan.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 28),
                      const Text(
                        'Nama Lengkap',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      AppTextField(
                        controller: _nameController,
                        label: '',
                        hint: 'Masukkan nama lengkap',
                        prefixIcon: const Icon(Icons.person_outline),
                        validator: Validators.name,
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Nomor HP',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      AppTextField(
                        controller: _phoneController,
                        label: '',
                        hint: '8123456789',
                        keyboardType: TextInputType.phone,
                        prefixIcon: const Icon(Icons.phone_outlined),
                        prefixText: '+62   ',
                        validator: Validators.phoneNumber,
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Password',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      AppTextField(
                        controller: _passwordController,
                        label: '',
                        hint: 'Minimal 8 karakter',
                        obscureText: viewModel.obscurePassword,
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: viewModel.obscurePassword
                              ? 'Tampilkan password'
                              : 'Sembunyikan password',
                          onPressed: context
                              .read<LoginViewModel>()
                              .togglePasswordVisibility,
                          icon: Icon(
                            viewModel.obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                        validator: Validators.password,
                      ),
                      if (viewModel.errorMessage != null) ...[
                        const SizedBox(height: 16),
                        ErrorBanner(message: viewModel.errorMessage!),
                      ],
                      const SizedBox(height: 24),
                      AppButton(
                        label: 'Daftar',
                        isLoading: viewModel.isLoading,
                        onPressed: _submit,
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: viewModel.isLoading ? null : _goToLogin,
                        child: const Text('Sudah punya akun? Masuk'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
