import 'package:flutter/material.dart';

import '../providers/notification_provider.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';

/// Tombol ikon lonceng dengan lencana jumlah notifikasi belum dibaca.
class NotificationBellButton extends StatelessWidget {
  const NotificationBellButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: NotificationProvider.instance,
      builder: (context, _) {
        final unreadCount = NotificationProvider.instance.unreadCount;
        final badgeText = unreadCount > 99 ? '99+' : unreadCount.toString();

        return GestureDetector(
          key: const ValueKey('notifications-bell-button'),
          onTap: () => Navigator.pushNamed(context, AppRoutes.notifications),
          child: Semantics(
            button: true,
            label: 'Notifikasi',
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    size: 15,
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
                        minWidth: 15,
                        minHeight: 15,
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
                          fontSize: 9,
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
      },
    );
  }
}
