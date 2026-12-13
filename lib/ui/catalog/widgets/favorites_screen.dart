import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/item.dart';
import '../../../routing/app_routes.dart';
import '../../core/themes/app_colors.dart';
import '../../core/widgets/cookbox_logo.dart';
import '../../core/widgets/notification_bell_button.dart';
import '../view_models/favorites_viewmodel.dart';

/// Layar Menu Favorit yang membaca daftar menu favorit dari [FavoritesViewModel].
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<FavoritesViewModel>().loadFavorites();
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<FavoritesViewModel>();
    final items = viewModel.favoriteItems;

    return Scaffold(
      backgroundColor: AppColors.background,
<<<<<<< HEAD
      appBar: const AppTopHeader(
        title: 'Menu Favorit Anda',
        showBackButton: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: viewModel.isLoading
                ? const Center(child: CircularProgressIndicator())
                : viewModel.errorMessage != null
                ? Center(child: Text(viewModel.errorMessage!))
                : items.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.favorite_border_rounded,
                            color: AppColors.muted,
                            size: 48,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Belum ada menu favorit. Tekan ikon hati untuk menyimpan menu.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, index) =>
                        _FavoriteMenuCard(item: items[index]),
                  ),
          ),
        ],
=======
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: LayoutBuilder(
                builder: (context, constraints) => Row(
                  children: [
                    IconButton(
                      tooltip: 'Kembali',
                      onPressed: () => Navigator.maybePop(context),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const CookBoxLogo(compact: true),
                    const Spacer(),
                    if (constraints.maxWidth >= 600) ...[
                      IconButton(
                        tooltip: 'Keranjang',
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRoutes.cart),
                        icon: const Icon(Icons.shopping_bag_outlined),
                      ),
                      IconButton(
                        tooltip: 'Profil Saya',
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRoutes.profile),
                        icon: const Icon(Icons.person_outline_rounded),
                      ),
                    ],
                    const NotificationBellButton(),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 6, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Menu Favorit Anda',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 20,
                  ),
                ),
              ),
            ),
            Expanded(
              child: viewModel.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : viewModel.errorMessage != null
                  ? Center(child: Text(viewModel.errorMessage!))
                  : items.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.favorite_border_rounded,
                              color: AppColors.muted,
                              size: 48,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Belum ada menu favorit. Tekan ikon hati untuk menyimpan menu.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.muted),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: items.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, index) =>
                          _FavoriteMenuCard(item: items[index]),
                    ),
            ),
          ],
        ),
>>>>>>> origin/main
      ),
    );
  }
}

class _FavoriteMenuCard extends StatelessWidget {
  const _FavoriteMenuCard({required this.item});

  final Item item;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('favorite-menu-${item.id}'),
        onTap: () =>
            Navigator.pushNamed(context, AppRoutes.detailMenu, arguments: item),
        child: SizedBox(
          height: 112,
          child: Row(
            children: [
              SizedBox(
                width: 112,
                child: item.imageUrl == null
                    ? const _FavoriteImageFallback()
                    : Image.network(
                        item.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const _FavoriteImageFallback(),
                      ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${item.category} · ${item.merchantName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 11,
                        ),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: AppColors.star,
                            size: 17,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            item.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            item.priceLabel,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                key: ValueKey('remove-favorite-${item.id}'),
                tooltip: 'Hapus dari favorit',
                onPressed: () =>
                    context.read<FavoritesViewModel>().toggle(item.id),
                icon: const Icon(
                  Icons.favorite_rounded,
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FavoriteImageFallback extends StatelessWidget {
  const _FavoriteImageFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.chipSelected,
      child: Center(
        child: Icon(
          Icons.restaurant_rounded,
          color: AppColors.primary,
          size: 32,
        ),
      ),
    );
  }
}
