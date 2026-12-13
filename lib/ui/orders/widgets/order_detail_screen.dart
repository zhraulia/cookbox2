import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/api_config.dart';
import '../../../domain/models/order.dart';
import '../../../domain/models/review.dart';
import '../../../routing/app_routes.dart';
import '../../../utils/error_message.dart';
import '../../../utils/formatters.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_spacing.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/order_detail_viewmodel.dart';
import '../view_models/order_status_viewmodel.dart';
import 'review_photo_preview.dart';

/// Layar detail satu pesanan yang membaca data dari [OrderDetailViewModel].
class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<OrderDetailViewModel>().loadOrderCommand.execute();
    });
  }

  Future<void> _confirmPayment() async {
    final viewModel = context.read<OrderDetailViewModel>();
    await viewModel.payOrderCommand.execute();
    if (!mounted) return;

    final result = viewModel.payOrderCommand.result;
    if (result is Ok<Order>) {
      context.read<OrderStatusViewModel>().addServerOrder(result.value);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pembayaran berhasil dikonfirmasi.')),
      );
    } else if (result is Error<Order>) {
      final msg = result.error.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<void> _openReviewScreen(Order order) async {
    final savedReview = await Navigator.pushNamed<Review>(
      context,
      AppRoutes.review,
      arguments: order,
    );
    if (!mounted || savedReview == null) return;

    context.read<OrderDetailViewModel>().setReview(savedReview);
    context.read<OrderStatusViewModel>().syncFromRepository();
  }

  Future<void> _confirmDeleteReview() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Hapus Ulasan?'),
        content: const Text('Apakah Anda yakin ingin menghapus ulasan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    final viewModel = context.read<OrderDetailViewModel>();
    await viewModel.deleteReviewCommand.execute();
    if (!mounted) return;

    final result = viewModel.deleteReviewCommand.result;
    if (result is Ok<void>) {
      context.read<OrderStatusViewModel>().syncFromRepository();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ulasan berhasil dihapus.')),
      );
    } else if (result is Error<void>) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessageOf(result.error)),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<OrderDetailViewModel>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        title: Text(
          'Detail Pesanan ${viewModel.orderCode}',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      body: SafeArea(child: _buildBody(viewModel)),
    );
  }

  Widget _buildBody(OrderDetailViewModel viewModel) {
    if (viewModel.isLoading) {
      return const LoadingView(message: 'Memuat detail pesanan...');
    }

    if (viewModel.isNotFound) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const EmptyView(
                message: 'Pesanan tidak ditemukan.',
                icon: Icons.receipt_long_outlined,
              ),
              const SizedBox(height: AppSpacing.field),
              FilledButton(
                onPressed: () => Navigator.maybePop(context),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                child: const Text('Kembali'),
              ),
            ],
          ),
        ),
      );
    }

    if (viewModel.errorMessage != null || viewModel.order == null) {
      return ErrorView(
        message: viewModel.errorMessage ?? 'Gagal memuat detail pesanan.',
        onRetry: viewModel.loadOrderCommand.execute,
      );
    }

    final order = viewModel.order!;
    final isPaid = order.paymentStatus == 'paid';
    final canPayNow = !isPaid && order.paymentMethod != 'Tunai Saat Terima/COD';
    final review = order.review;
    final hasReviewPhoto =
        review != null && ApiConfig.resolveMediaUrl(review.photoUrl) != null;

    return RefreshIndicator(
      onRefresh: viewModel.loadOrderCommand.execute,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '#${order.id}',
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _StatusBadge(
                      label: order.status.label,
                      background: AppColors.softAccent,
                      foreground: AppColors.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _formatDateTime(order.createdAt),
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    _StatusBadge(
                      label: isPaid ? 'Sudah Dibayar' : 'Belum Dibayar',
                      background: isPaid
                          ? AppColors.tagBackground
                          : AppColors.neutralLight,
                      foreground: isPaid ? AppColors.ink : AppColors.muted,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.field),
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pengantaran',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                _DetailRow(label: 'Metode', value: order.deliveryMethod),
                const SizedBox(height: 6),
                _DetailRow(label: 'Alamat', value: order.deliveryAddress),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.field),
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daftar Menu (${order.items.length} item)',
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                for (var i = 0; i < order.items.length; i++) ...[
                  if (i > 0) const Divider(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.items[i].item.title,
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${order.items[i].item.merchantName} • '
                              '${order.items[i].quantity}x '
                              '${AppFormatters.rupiah(order.items[i].item.price)}',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        AppFormatters.rupiah(order.items[i].subtotal),
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.field),
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Rincian Pembayaran',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                _DetailRow(label: 'Metode Bayar', value: order.paymentMethod),
                const SizedBox(height: 6),
                _DetailRow(
                  label: 'Subtotal',
                  value: AppFormatters.rupiah(order.subtotal),
                ),
                const SizedBox(height: 6),
                _DetailRow(
                  label: 'Ongkos Kirim',
                  value: AppFormatters.rupiah(order.deliveryFee),
                ),
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      order.totalLabel,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                if (canPayNow) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: viewModel.isPaying ? null : _confirmPayment,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        minimumSize: const Size.fromHeight(44),
                      ),
                      child: viewModel.isPaying
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.surface,
                              ),
                            )
                          : const Text('Konfirmasi Pembayaran'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (review != null) ...[
            const SizedBox(height: AppSpacing.field),
            _SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Ulasan Anda',
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: viewModel.isDeletingReview
                            ? null
                            : () => _openReviewScreen(order),
                        child: const Text('Ubah'),
                      ),
                      TextButton(
                        onPressed: viewModel.isDeletingReview
                            ? null
                            : _confirmDeleteReview,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.error,
                        ),
                        child: const Text('Hapus'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      for (var i = 0; i < 5; i++)
                        Icon(
                          i < review.rating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: AppColors.star,
                          size: 18,
                        ),
                      const SizedBox(width: 6),
                      Text(
                        'Rating: ${review.rating}/5',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (review.comment.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      review.comment,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (hasReviewPhoto) ...[
                    const SizedBox(height: 12),
                    ReviewPhotoPreview(photoUrl: review.photoUrl!),
                  ],
                ],
              ),
            ),
          ] else if (order.status == OrderStatus.selesai) ...[
            const SizedBox(height: AppSpacing.field),
            _SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Pesanan sudah selesai',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Bagikan penilaian dan foto masakanmu untuk membantu pembeli lain.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    icon: const Icon(Icons.rate_review_outlined, size: 18),
                    label: const Text('Beri Ulasan'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                    ),
                    onPressed: () => _openReviewScreen(order),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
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

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.page),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 105,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
