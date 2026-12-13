import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/item.dart';
import '../../../routing/app_routes.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_spacing.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/umkm_detail_viewmodel.dart';

const double _iconSize = 18;
const double _menuIconSize = 28;
const double _stateHeight = 140;

/// Layar Detail UMKM tipis yang membaca state dari [UmkmDetailViewModel].
class UmkmDetailScreen extends StatelessWidget {
  const UmkmDetailScreen({super.key});

  void _openMenu(BuildContext context, Item item) {
    Navigator.pushNamed(context, AppRoutes.detailMenu, arguments: item);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<UmkmDetailViewModel>();
    final umkm = viewModel.umkm;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Text(
          umkm.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          _SectionCard(
            title: 'Tentang UMKM',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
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
                    const SizedBox(width: AppSpacing.field),
                    Text(
                      umkm.category,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.small),
                Text(umkm.description, style: textTheme.bodyMedium),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.field),
          _SectionCard(
            title: 'Lokasi dan Kontak',
            child: Column(
              children: [
                _IconText(
                  icon: Icons.location_on_outlined,
                  text: umkm.address ?? 'Alamat tidak tersedia',
                ),
                const SizedBox(height: AppSpacing.field),
                _IconText(
                  icon: Icons.phone_outlined,
                  text: umkm.phoneNumber ?? 'Nomor tidak tersedia',
                ),
                if (viewModel.distanceLabel != null) ...[
                  const SizedBox(height: AppSpacing.field),
                  _IconText(
                    icon: Icons.near_me_outlined,
                    text: viewModel.distanceLabel!,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.field),
          _SectionCard(
            title: 'Menu dari UMKM Ini',
            child: _buildMenuContent(context, viewModel),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuContent(
    BuildContext context,
    UmkmDetailViewModel viewModel,
  ) {
    if (viewModel.isLoadingMenus) {
      return const SizedBox(
        height: _stateHeight,
        child: LoadingView(message: 'Memuat menu...'),
      );
    }
    if (viewModel.hasMenuError) {
      return ErrorView(
        message: viewModel.errorMessage,
        onRetry: viewModel.loadMenusCommand.execute,
      );
    }
    if (viewModel.menus.isEmpty) {
      return const EmptyView(
        message: 'Belum ada menu terdaftar untuk toko ini.',
        icon: Icons.no_food_outlined,
      );
    }
    return Column(
      children: viewModel.menus
          .map(
            (item) => _MenuTile(
              item: item,
              onTap: () => _openMenu(context, item),
            ),
          )
          .toList(),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.page),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.field),
          child,
        ],
      ),
    );
  }
}

class _IconText extends StatelessWidget {
  const _IconText({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: _iconSize, color: AppColors.accent),
        const SizedBox(width: AppSpacing.small),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ],
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.item, required this.onTap});

  final Item item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
          padding: const EdgeInsets.all(AppSpacing.field),
          child: Row(
            children: [
              const Icon(
                Icons.restaurant_rounded,
                size: _menuIconSize,
                color: AppColors.accent,
              ),
              const SizedBox(width: AppSpacing.field),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.small),
                    Text(
                      item.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.small),
                    Text(
                      item.priceLabel,
                      style: textTheme.bodyLarge?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
