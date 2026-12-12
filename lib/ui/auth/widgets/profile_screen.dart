import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../routing/app_routes.dart';
import '../../core/themes/app_colors.dart';
import '../view_models/login_viewmodel.dart';

/// Halaman profil dasar pengguna yang sedang login.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu perlu login kembali untuk masuk ke CookBox.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (shouldLogout != true || !context.mounted) return;

    final viewModel = context.read<LoginViewModel>();
    await viewModel.logout();
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<LoginViewModel>().currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Profil Saya'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const CircleAvatar(
              radius: 42,
              backgroundColor: AppColors.chipSelected,
              child: Icon(
                Icons.person_rounded,
                size: 48,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              user?.name ?? 'Pengguna CookBox',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 28),
            Card(
              color: AppColors.surface,
              child: ListTile(
                leading: const Icon(Icons.person_outline_rounded),
                title: const Text('Data akun'),
                subtitle: Text('ID pengguna: ${user?.id ?? '-'}'),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              color: AppColors.surface,
              child: ListTile(
                leading: const Icon(Icons.phone_outlined),
                title: const Text('Nomor telepon'),
                subtitle: Text(user?.phoneNumber ?? 'Nomor HP tidak tersedia'),
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _confirmLogout(context),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Logout'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
