import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/faq_item.dart';
import '../../../domain/models/support_report.dart';
import '../../../routing/app_routes.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_text_styles.dart';
import '../../core/widgets/app_bottom_navigation.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/support_viewmodel.dart';

/// Layar Pusat Bantuan CookBox yang membaca FAQ & riwayat laporan dari
/// [SupportViewModel] dan memetakan `iconName`/`colorHex` di lapisan UI.
class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SupportViewModel>();
    const primaryColor = AppColors.primary;
    const bgColor = AppColors.background;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        leading: Container(
          margin: const EdgeInsets.all(8.0),
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.arrow_back, color: AppColors.ink, size: 20),
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              }
            },
          ),
        ),
        titleSpacing: 0,
        title: const Text('Pusat Bantuan', style: AppTextStyles.titleMedium),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.notifications),
          ),
          const Padding(
            padding: EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              radius: 14,
              backgroundColor: AppColors.muted,
              child: Icon(Icons.person, size: 18, color: AppColors.surface),
            ),
          ),
        ],
      ),
      body: _buildBody(context, viewModel, primaryColor),
      bottomNavigationBar: const AppBottomNavigation(
        currentRoute: AppRoutes.support,
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    SupportViewModel viewModel,
    Color primaryColor,
  ) {
    if (!viewModel.hasLoaded && viewModel.isLoading) {
      return const LoadingView(message: 'Memuat pusat bantuan...');
    }
    if (!viewModel.hasLoaded && viewModel.errorMessage != null) {
      return ErrorView(
        message: viewModel.errorMessage!,
        onRetry: viewModel.loadData,
      );
    }

    return RefreshIndicator(
      onRefresh: viewModel.loadData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildBannerHeader(primaryColor, viewModel),
            _buildTopicCategories(viewModel),
            if (viewModel.isLoading) const LinearProgressIndicator(),
            if (viewModel.errorMessage != null) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Text(
                  viewModel.errorMessage!,
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextButton.icon(
                  onPressed: viewModel.loadData,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba lagi'),
                ),
              ),
            ],
            _buildFaqSection(viewModel, primaryColor),
            _buildGoToReportCard(context, viewModel, primaryColor),
            _buildReportHistory(context, viewModel.reportHistory),
          ],
        ),
      ),
    );
  }

  Widget _buildBannerHeader(
    Color primaryColor,
    SupportViewModel viewModel,
  ) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: primaryColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              '🟢 Layanan Siap 24/7',
              style: TextStyle(color: Colors.white, fontSize: 10),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Pusat Bantuan CookBox',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Ada kendala pesanan, paket bahan masak, atau resep? Kami siap membantu.',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                const Icon(Icons.search, color: Colors.grey, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    textInputAction: TextInputAction.search,
                    onChanged: viewModel.updateSearchQuery,
                    onSubmitted: viewModel.searchFaqs,
                    decoration: const InputDecoration(
                      hintText: 'Cari kendala atau topik FAQ...',
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    style: const TextStyle(color: AppColors.ink, fontSize: 12),
                  ),
                ),
                IconButton(
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: () => viewModel.searchFaqs(viewModel.searchQuery),
                  icon: CircleAvatar(
                    radius: 12,
                    backgroundColor: primaryColor,
                    child: const Icon(
                      Icons.arrow_forward,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopicCategories(SupportViewModel viewModel) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final topic in SupportViewModel.topics)
            _buildChip(viewModel, topic),
        ],
      ),
    );
  }

  Widget _buildChip(SupportViewModel viewModel, String label) {
    final isSelected = viewModel.selectedTopic == label;

    return GestureDetector(
      onTap: () => viewModel.selectTopic(label),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.chipSelected : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.transparent : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColors.primary : AppColors.ink,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildFaqSection(SupportViewModel viewModel, Color primaryColor) {
    final displayedFaqs = viewModel.displayedFaqs;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('FAQ', style: AppTextStyles.titleSmall),
              GestureDetector(
                onTap: viewModel.toggleShowAllFaq,
                child: Text(
                  viewModel.showAllFaq ? 'Tutup' : 'Lihat Semua',
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (displayedFaqs.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'Belum ada FAQ untuk kategori ini.',
                style: AppTextStyles.bodyMuted,
              ),
            )
          else
            ...displayedFaqs.map(_buildFaqTile),
        ],
      ),
    );
  }

  Widget _buildFaqTile(FaqItem faq) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ExpansionTile(
        leading: Icon(
          _mapFaqIcon(faq.iconName),
          color: _parseHexColor(faq.colorHex),
        ),
        title: Text(
          faq.question,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 0, 16.0, 16.0),
            child: Text(
              faq.answer,
              style: const TextStyle(fontSize: 12, color: AppColors.ink),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoToReportCard(
    BuildContext context,
    SupportViewModel viewModel,
    Color primaryColor,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primaryColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: primaryColor),
              const SizedBox(width: 8),
              const Text(
                'Layanan Pengaduan Pelanggan',
                style: AppTextStyles.titleSmall,
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Ada item tertinggal atau kemasan bermasalah? Ajukan laporan langsung ke tim kami.',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: ElevatedButton(
              onPressed: () async {
                final created = await Navigator.pushNamed(
                  context,
                  AppRoutes.addReport,
                  arguments: 'Pesanan & Pengiriman Bahan',
                );
                if (created != null) {
                  await viewModel.refreshReports();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Buat Laporan Pengaduan',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportHistory(
    BuildContext context,
    List<SupportReport> reports,
  ) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Riwayat Laporan Saya', style: AppTextStyles.titleSmall),
          const SizedBox(height: 12),
          if (reports.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Belum ada laporan pengaduan.',
                style: AppTextStyles.bodyMuted,
              ),
            )
          else
            ...reports.map((report) {
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                color: AppColors.surface,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Navigator.pushNamed(
                    context,
                    AppRoutes.reportDetail,
                    arguments: report.id,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              report.id,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.amber.shade100,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                _statusLabel(report.status),
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.orange,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          report.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        Text(report.description, style: AppTextStyles.caption),
                        if (report.createdAt != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _formatDateTime(report.createdAt!),
                            style: AppTextStyles.bodyMuted,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase().trim()) {
      case 'diproses':
        return 'Diproses';
      case 'dibalas':
        return 'Dibalas';
      case 'selesai':
        return 'Selesai';
      default:
        return status;
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} $hour:$minute';
  }

  IconData _mapFaqIcon(String iconName) {
    switch (iconName) {
      case 'shopping_bag_outlined':
        return Icons.shopping_bag_outlined;
      case 'payment':
        return Icons.payment;
      case 'verified_user_outlined':
        return Icons.verified_user_outlined;
      case 'ac_unit':
        return Icons.ac_unit;
      default:
        return Icons.help_outline_rounded;
    }
  }

  Color _parseHexColor(String colorHex) {
    final cleaned = colorHex.replaceFirst('#', '');
    final parsed = int.tryParse('FF$cleaned', radix: 16);
    return parsed != null ? Color(parsed) : Colors.orange;
  }
}
