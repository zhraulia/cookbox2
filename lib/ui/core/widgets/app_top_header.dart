import 'package:flutter/material.dart';

import '../../../routing/app_routes.dart';
import '../themes/app_colors.dart';
import '../themes/app_spacing.dart';
import 'cookbox_logo.dart';
import 'notification_bell_button.dart';

/// Header bersama untuk seluruh layar utama pada navigasi aplikasi.
///
/// Aksi di header sengaja dipusatkan di sini agar ukuran tombol, ikon profil,
/// keranjang, favorit, dan badge notifikasi selalu sama di setiap layar.
class AppTopHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppTopHeader({
    super.key,
    this.title,
    this.bottom,
    this.showBackButton = false,
    this.backButtonKey,
    this.favoriteAction,
    this.notificationAction,
    this.extraActions = const [],
  });

  final String? title;
  final PreferredSizeWidget? bottom;
  final bool showBackButton;
  final Key? backButtonKey;
  final Widget? favoriteAction;
  final Widget? notificationAction;
  final List<Widget> extraActions;

  @override
  Size get preferredSize =>
      Size.fromHeight(58 + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.ink,
      elevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: AppSpacing.page,
      title: Row(
        children: [
          if (showBackButton)
            IconButton(
              key: backButtonKey,
              tooltip: 'Kembali',
              onPressed: () => Navigator.maybePop(context),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 32, height: 32),
              icon: const Icon(Icons.arrow_back_rounded, size: 21),
            ),
          if (showBackButton) const SizedBox(width: 6),
          const CookBoxLogo(compact: true),
          if (title != null) ...[
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ] else
            const Spacer(),
          ...extraActions,
          favoriteAction ??
              _HeaderAction(
                key: const ValueKey('favorites-page-link'),
                icon: Icons.favorite_border_rounded,
                tooltip: 'Menu favorit Anda',
                onTap: () => Navigator.pushNamed(context, AppRoutes.favorites),
              ),
          const SizedBox(width: 8),
          _HeaderAction(
            icon: Icons.shopping_bag_outlined,
            tooltip: 'Keranjang',
            onTap: () => Navigator.pushNamed(context, AppRoutes.cart),
          ),
          const SizedBox(width: 8),
          _HeaderAction(
            icon: Icons.person_outline_rounded,
            tooltip: 'Profil Saya',
            onTap: () => Navigator.pushNamed(context, AppRoutes.profile),
          ),
          const SizedBox(width: 8),
          notificationAction ?? const NotificationBellButton(),
        ],
      ),
      bottom: bottom,
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surface,
            border: Border.all(color: AppColors.border),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 20, color: AppColors.muted),
        ),
      ),
    );
  }
}
