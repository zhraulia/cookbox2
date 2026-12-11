import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/promo_repository.dart';
import '../../../data/repositories/umkm_repository.dart';
import '../../../domain/models/umkm_promo.dart';
import '../../../routing/app_routes.dart';
import '../../umkm/view_models/promo_notification_viewmodel.dart';
import '../themes/app_colors.dart';
import '../themes/app_spacing.dart';

/// Membuka lembar notifikasi promo dalam aplikasi dengan ViewModel terinjeksi.
Future<void> showPromoNotificationSheet(BuildContext context) {
  final umkmRepository = context.read<UmkmRepository>();
  final promoRepository = context.read<PromoRepository>();

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => ChangeNotifierProvider<PromoNotificationViewModel>(
      create: (_) => PromoNotificationViewModel(
        umkmRepository: umkmRepository,
        promoRepository: promoRepository,
      )..loadPromosCommand.execute(),
      child: const PromoNotificationSheet(),
    ),
  );
}

/// Lembar notifikasi promo UMKM yang cocok dengan preferensi pengguna.
class PromoNotificationSheet extends StatelessWidget {
  const PromoNotificationSheet({super.key});

  void _open(
    BuildContext context,
    PromoNotificationViewModel viewModel,
    PromoMatch match,
  ) {
    viewModel.markAsRead(match.promo.id);
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.pushNamed(AppRoutes.umkmDetail, arguments: match.umkm);
  }

  String _formatTime(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);
    if (difference.inDays < 1) {
      return 'hari ini';
    }
    return '${difference.inDays} hari lalu';
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PromoNotificationViewModel>();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radius),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHeader(context),
          const Divider(height: 1, color: AppColors.border),
          Expanded(child: _buildBody(context, viewModel)),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.page,
        vertical: AppSpacing.top,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Notifikasi Promo UMKM',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.ink,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: AppColors.muted),
            onPressed: () => Navigator.pop(context),
            tooltip: 'Tutup',
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    PromoNotificationViewModel viewModel,
  ) {
    if (viewModel.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (viewModel.hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppColors.error),
              const SizedBox(height: AppSpacing.field),
              Text(
                viewModel.errorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.ink),
              ),
              const SizedBox(height: AppSpacing.field),
              FilledButton(
                onPressed: viewModel.loadPromosCommand.execute,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radius),
                  ),
                ),
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final inbox = viewModel.inbox;
    if (inbox.isEmpty) {
      return _buildEmpty();
    }
    return _buildList(context, viewModel, inbox);
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.page),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.notifications_off_outlined,
              size: 48,
              color: AppColors.muted,
            ),
            const SizedBox(height: AppSpacing.field),
            const Text(
              'Belum ada promo yang cocok',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: AppSpacing.small),
            const Text(
              'Ikuti UMKM favoritmu dan atur pilihan promo untuk mendapatkan notifikasi promo di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    PromoNotificationViewModel viewModel,
    List<PromoMatch> inbox,
  ) {
    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.page),
      itemCount: inbox.length,
      itemBuilder: (context, index) {
        final match = inbox[index];
        final umkm = match.umkm;
        final promo = match.promo;
        final isRead = viewModel.isRead(promo.id);

        return Card(
          elevation: 0,
          color: isRead ? AppColors.surface : AppColors.softAccent,
          margin: const EdgeInsets.only(bottom: AppSpacing.field),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
            side: const BorderSide(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _open(context, viewModel, match),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.page),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (!isRead) ...[
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.small),
                      ],
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isRead
                              ? AppColors.neutralLight
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.compactRadius,
                          ),
                        ),
                        child: Text(
                          promo.type,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.small),
                      Text(
                        _formatTime(promo.createdAt),
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        color: AppColors.muted,
                        tooltip: 'Tutup notifikasi',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () => viewModel.dismiss(promo.id),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.small),
                  Text(
                    umkm.name,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    promo.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: isRead ? FontWeight.w600 : FontWeight.bold,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.small),
                  Text(
                    'Sesuai preferensimu: ${umkm.promo?.summary}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: isRead ? AppColors.muted : AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.field),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: () => _open(context, viewModel, match),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radius,
                          ),
                        ),
                      ),
                      child: const Text('Lihat toko dan menu'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
