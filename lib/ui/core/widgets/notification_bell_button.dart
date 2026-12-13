import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../routing/app_routes.dart';
import '../../notifications/view_models/notification_viewmodel.dart';
import '../themes/app_colors.dart';

/// Tombol ikon lonceng dengan lencana jumlah notifikasi belum dibaca.
/// Membaca [NotificationViewModel] dari Provider (tanpa singleton global).
class NotificationBellButton extends StatelessWidget {
  const NotificationBellButton({
    super.key,
    this.onTap,
    this.badgeCount,
    this.tooltip = 'Notifikasi',
  });

  final VoidCallback? onTap;
  final int? badgeCount;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    if (badgeCount != null) return _buildButton(context, badgeCount!);

    var hasNotificationViewModel = true;
    try {
      Provider.of<NotificationViewModel>(context, listen: false);
    } on ProviderNotFoundException {
      hasNotificationViewModel = false;
    }
    if (!hasNotificationViewModel) return _buildButton(context, 0);

    return Selector<NotificationViewModel, int>(
      selector: (context, vm) => vm.unreadCount,
      builder: (context, unreadCount, child) =>
          _buildButton(context, unreadCount),
    );
  }

  Widget _buildButton(BuildContext context, int unreadCount) {
    final badgeText = unreadCount > 99 ? '99+' : unreadCount.toString();

    return GestureDetector(
      key: const ValueKey('notifications-bell-button'),
      onTap:
          onTap ?? () => Navigator.pushNamed(context, AppRoutes.notifications),
      child: Semantics(
        button: true,
        label: tooltip,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                size: 20,
                color: AppColors.muted,
              ),
            ),
            if (unreadCount > 0)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    badgeText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
