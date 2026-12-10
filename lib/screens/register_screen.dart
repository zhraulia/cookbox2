import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/login_provider.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../utils/validators.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/cookbox_logo.dart';
import '../widgets/state_views.dart';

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

    final provider = context.read<LoginProvider>();
    final success = await provider.register(
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (!success) {
      final message = provider.errorMessage ?? 'Pendaftaran belum berhasil.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      return;
    }

    // Hapus riwayat layar agar pengguna tidak bisa kembali ke Register/Login.
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.home,
      (_) => false,
    );
  }

  void _goToLogin() {
    context.read<LoginProvider>().clearError();
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacementNamed(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LoginProvider>();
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
                        obscureText: provider.obscurePassword,
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: provider.obscurePassword
                              ? 'Tampilkan password'
                              : 'Sembunyikan password',
                          onPressed: context
                              .read<LoginProvider>()
                              .togglePasswordVisibility,
                          icon: Icon(
                            provider.obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                        validator: Validators.password,
                      ),
                      if (provider.errorMessage != null) ...[
                        const SizedBox(height: 16),
                        ErrorBanner(message: provider.errorMessage!),
                      ],
                      const SizedBox(height: 24),
                      AppButton(
                        label: 'Daftar',
                        isLoading: provider.isLoading,
                        onPressed: _submit,
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: provider.isLoading ? null : _goToLogin,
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
