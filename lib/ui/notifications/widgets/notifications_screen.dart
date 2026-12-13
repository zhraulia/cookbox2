import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/app_notification.dart';
import '../../core/notification_coordinator.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_spacing.dart';
import '../../core/widgets/app_top_header.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/notification_viewmodel.dart';

/// Layar riwayat notifikasi pengguna (`GET /notifications`).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _unreadOnly = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() {
    return context.read<NotificationViewModel>().loadNotifications(
      unreadOnly: _unreadOnly,
    );
  }

  void _onTapNotification(AppNotification item) {
    if (!item.isRead) {
      unawaited(context.read<NotificationViewModel>().markAsRead(item.id));
    }
    context.read<NotificationCoordinator>().handleNotificationTap({
      'type': item.type,
      if (item.relatedId != null) 'relatedId': item.relatedId,
      'notificationId': item.id,
      'title': item.title,
      'body': item.body,
    });
  }

  Future<void> _onMarkAllRead() async {
    final ok = await context.read<NotificationViewModel>().markAllAsRead();
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menandai semua notifikasi.')),
      );
    }
  }

  Future<void> _onDelete(AppNotification item) async {
    final ok = await context.read<NotificationViewModel>().deleteNotification(
      item.id,
    );
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menghapus notifikasi.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<NotificationViewModel>();
    final items = viewModel.items;
    final unreadCount = viewModel.unreadCount;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppTopHeader(title: 'Notifikasi', showBackButton: true),
      body: Column(
        children: [
          if (unreadCount > 0)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: AppSpacing.page, top: 4),
                child: TextButton(
                  onPressed: _onMarkAllRead,
                  child: const Text('Tandai dibaca'),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              10,
              AppSpacing.page,
              6,
            ),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: !_unreadOnly,
                  onSelected: (selected) {
                    if (!selected || !_unreadOnly) return;
                    setState(() => _unreadOnly = false);
                    _load();
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text('Belum dibaca ($unreadCount)'),
                  selected: _unreadOnly,
                  onSelected: (selected) {
                    if (!selected || _unreadOnly) return;
                    setState(() => _unreadOnly = true);
                    _load();
                  },
                ),
              ],
            ),
          ),
          Expanded(child: _buildBody(viewModel, items)),
        ],
      ),
    );
  }

  Widget _buildBody(
    NotificationViewModel viewModel,
    List<AppNotification> items,
  ) {
    if (viewModel.isLoading && items.isEmpty) {
      return const LoadingView(message: 'Memuat notifikasi...');
    }

    if (viewModel.errorMessage != null && items.isEmpty) {
      return ErrorView(message: viewModel.errorMessage!, onRetry: _load);
    }

    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: const [
            SizedBox(height: 120),
            EmptyView(
              message: 'Belum ada notifikasi.',
              icon: Icons.notifications_none_rounded,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.page),
        itemCount: items.length,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final item = items[index];
          return _NotificationCard(
            item: item,
            onTap: () => _onTapNotification(item),
            onDelete: () => _onDelete(item),
          );
        },
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.item,
    required this.onTap,
    required this.onDelete,
  });

  final AppNotification item;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radius),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.page),
        decoration: BoxDecoration(
          color: item.isRead ? AppColors.surface : AppColors.softAccent,
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          border: Border.all(
            color: item.isRead ? AppColors.border : AppColors.infoAccent,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(_iconForType(item.type), size: 20, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 13,
                            fontWeight: item.isRead
                                ? FontWeight.w600
                                : FontWeight.w800,
                          ),
                        ),
                      ),
                      if (!item.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(left: 6),
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.body,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _formatDateTime(item.createdAt),
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 18),
              color: AppColors.muted,
              tooltip: 'Hapus notifikasi',
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'order_confirmed':
      case 'order_status':
        return Icons.receipt_long_outlined;
      case 'payment':
        return Icons.payments_outlined;
      case 'promo':
      case 'umkm_update':
        return Icons.local_offer_outlined;
      case 'report_reply':
        return Icons.support_agent_outlined;
      default:
        return Icons.notifications_none_rounded;
    }
  }

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} $hour:$minute';
  }
}
