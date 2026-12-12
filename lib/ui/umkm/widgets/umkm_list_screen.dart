import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/promo_preference.dart';
import '../../../domain/models/umkm.dart';
import '../../../routing/app_routes.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_spacing.dart';
import '../../core/widgets/promo_notification_sheet.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/app_bottom_navigation.dart';
import '../view_models/umkm_list_viewmodel.dart';

const double _iconSize = 16;
const double _chipRowHeight = 40;

class UmkmListScreen extends StatefulWidget {
  const UmkmListScreen({super.key});

  @override
  State<UmkmListScreen> createState() => _UmkmListScreenState();
}

class _UmkmListScreenState extends State<UmkmListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final viewModel = context.read<UmkmListViewModel>();
      viewModel.loadUmkmCommand.execute();
      viewModel.loadLocationCommand.execute();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        persist: false,
      ),
    );
  }

  Future<void> _openPromoForm(Umkm umkm) async {
    final result = await Navigator.pushNamed<PromoPreference>(
      context,
      AppRoutes.promoForm,
      arguments: umkm,
    );

    if (!mounted || result == null) return;

    final outcome = await context.read<UmkmListViewModel>().savePromoPreference(
      umkm,
      result,
    );
    if (!mounted) return;

    if (outcome.firstMatchingPromo != null) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Promo cocok ditemukan: ${outcome.firstMatchingPromo!.title}',
          ),
          duration: const Duration(seconds: 2),
          persist: false,
          action: SnackBarAction(
            label: 'Lihat',
            onPressed: () => showPromoNotificationSheet(context),
          ),
        ),
      );
    } else {
      _showMessage(
        outcome.wasFollowing
            ? 'Pilihan promo ${outcome.umkm.name} diperbarui'
            : 'Kamu mengikuti ${outcome.umkm.name}',
      );
    }
  }

  Future<void> _unfollow(Umkm umkm) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Berhenti mengikuti?'),
        content: Text('Kamu tidak akan menerima promo dari ${umkm.name} lagi.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Berhenti'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final updated = await context.read<UmkmListViewModel>().unfollowUmkm(
      umkm.id,
    );
    if (!mounted) return;
    _showMessage('Berhenti mengikuti ${updated.name}');
  }

  void _openDetail(Umkm umkm) {
    Navigator.pushNamed(context, AppRoutes.umkmDetail, arguments: umkm);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<UmkmListViewModel>();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text(
          'UMKM Lokal',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Notifikasi Promo',
            onPressed: () async {
              await showPromoNotificationSheet(context);
              if (mounted) {
                viewModel.refreshNotificationCount();
              }
            },
            icon: Badge(
              isLabelVisible: viewModel.matchingPromosCount > 0,
              label: Text('${viewModel.matchingPromosCount}'),
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchAndFilter(viewModel),
          Expanded(child: _buildContent(viewModel)),
        ],
      ),
      bottomNavigationBar: const AppBottomNavigation(
        currentRoute: AppRoutes.umkmList,
      ),
    );
  }

  Widget _buildSearchAndFilter(UmkmListViewModel viewModel) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.all(AppSpacing.page),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: viewModel.setSearchQuery,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari nama UMKM...',
              prefixIcon: const Icon(Icons.search, color: AppColors.accent),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radius),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.field),
          SizedBox(
            height: _chipRowHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: UmkmListViewModel.categories.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(width: AppSpacing.small),
              itemBuilder: (context, index) {
                final category = UmkmListViewModel.categories[index];
                final isSelected = viewModel.selectedCategory == category;
                return ChoiceChip(
                  label: Text(category),
                  selected: isSelected,
                  showCheckmark: false,
                  onSelected: (_) => viewModel.setSelectedCategory(category),
                  selectedColor: AppColors.accent,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : AppColors.ink,
                  ),
                  side: const BorderSide(color: AppColors.border),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(UmkmListViewModel viewModel) {
    if (viewModel.isLoading) {
      return const LoadingView(message: 'Memuat daftar UMKM...');
    }
    if (viewModel.hasError) {
      return ErrorView(
        message: viewModel.errorMessage,
        onRetry: viewModel.loadUmkmCommand.execute,
      );
    }
    return _buildList(viewModel);
  }

  Widget _buildEmpty(UmkmListViewModel viewModel) {
    final hasQuery = viewModel.searchQuery.trim().isNotEmpty;

    if (viewModel.selectedCategory == UmkmListViewModel.followedFilter &&
        !hasQuery) {
      return const EmptyView(
        message: 'Kamu belum mengikuti UMKM mana pun.',
        icon: Icons.notifications_none,
      );
    }

    final isFiltering = hasQuery || viewModel.selectedCategory != 'Semua';
    return EmptyView(
      message: isFiltering
          ? 'UMKM yang kamu cari tidak ditemukan.'
          : 'Belum ada UMKM.',
      icon: isFiltering ? Icons.search_off_rounded : Icons.storefront_outlined,
    );
  }

  Widget _buildList(UmkmListViewModel viewModel) {
    final umkmList = viewModel.filteredUmkm;
    if (umkmList.isEmpty) return _buildEmpty(viewModel);

    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.page),
      itemCount: umkmList.length,
      itemBuilder: (context, index) {
        final umkm = umkmList[index];
        return _UmkmCard(
          umkm: umkm,
          distance: viewModel.distanceLabelFor(umkm),
          onTap: () => _openDetail(umkm),
          onFollow: () => _openPromoForm(umkm),
          onEdit: () => _openPromoForm(umkm),
          onUnfollow: () => _unfollow(umkm),
        );
      },
    );
  }
}

class _UmkmCard extends StatelessWidget {
  final Umkm umkm;
  final String? distance;
  final VoidCallback onTap;
  final VoidCallback onFollow;
  final VoidCallback onEdit;
  final VoidCallback onUnfollow;

  const _UmkmCard({
    required this.umkm,
    this.distance,
    required this.onTap,
    required this.onFollow,
    required this.onEdit,
    required this.onUnfollow,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final promo = umkm.promo;

    return Card(
      elevation: 0,
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: AppSpacing.field),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(umkm.name, style: textTheme.headlineSmall),
                  ),
                  const SizedBox(width: AppSpacing.field),
                  const Icon(
                    Icons.star,
                    size: _iconSize,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: AppSpacing.small),
                  Text(
                    umkm.rating.toStringAsFixed(1),
                    style: textTheme.bodyLarge,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.small),
              Row(
                children: [
                  Text(
                    umkm.category,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (distance != null) ...[
                    const SizedBox(width: AppSpacing.small),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.small,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.neutralLight,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.compactRadius,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.near_me_outlined,
                            size: 14,
                            color: AppColors.muted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            distance!,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.small),
              Text(umkm.description, style: textTheme.bodyMedium),
              const SizedBox(height: AppSpacing.small),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: _iconSize,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: AppSpacing.small),
                  Expanded(
                    child: Text(
                      umkm.address ?? 'Alamat tidak tersedia',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
              if (promo != null) ...[
                const SizedBox(height: AppSpacing.small),
                _PromoSummary(promo: promo),
              ],
              const SizedBox(height: AppSpacing.field),
              _FollowActions(
                umkm: umkm,
                onFollow: onFollow,
                onEdit: onEdit,
                onUnfollow: onUnfollow,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ringkasan pilihan promo yang tampil di kartu setelah UMKM diikuti.
class _PromoSummary extends StatelessWidget {
  final PromoPreference promo;

  const _PromoSummary({required this.promo});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        const Icon(
          Icons.local_offer_outlined,
          size: _iconSize,
          color: AppColors.primary,
        ),
        const SizedBox(width: AppSpacing.small),
        Expanded(
          child: Text(
            'Promo: ${promo.summary}',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// Tombol aksi pada kartu: "Ikuti" saat belum diikuti,
/// "Ubah Promo" dan "Berhenti" saat sudah diikuti.
class _FollowActions extends StatelessWidget {
  final Umkm umkm;
  final VoidCallback onFollow;
  final VoidCallback onEdit;
  final VoidCallback onUnfollow;

  const _FollowActions({
    required this.umkm,
    required this.onFollow,
    required this.onEdit,
    required this.onUnfollow,
  });

  @override
  Widget build(BuildContext context) {
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radius),
    );

    return Align(
      alignment: Alignment.centerRight,
      child: umkm.isFollowing
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: onUnfollow,
                  child: const Text('Berhenti'),
                ),
                const SizedBox(width: AppSpacing.small),
                OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Ubah Promo'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: buttonShape,
                  ),
                ),
              ],
            )
          : FilledButton.icon(
              onPressed: onFollow,
              icon: const Icon(Icons.add),
              label: const Text('Ikuti'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: buttonShape,
              ),
            ),
    );
  }
}
