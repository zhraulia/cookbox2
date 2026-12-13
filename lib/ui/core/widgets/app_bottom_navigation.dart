import 'package:flutter/material.dart';

import '../../../routing/app_routes.dart';
import '../themes/app_colors.dart';

/// Navigasi utama yang dipakai bersama oleh layar utama aplikasi.
class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({super.key, required this.currentRoute});

  final String currentRoute;

  @override
  Widget build(BuildContext context) {
    final items = <({String route, IconData icon, String label})>[
      (route: AppRoutes.home, icon: Icons.home_rounded, label: 'Beranda'),
      (
        route: AppRoutes.menuCatalog,
        icon: Icons.restaurant_menu,
        label: 'Menu',
      ),
      (route: AppRoutes.orders, icon: Icons.receipt_long, label: 'Pesanan'),
      (
        route: AppRoutes.umkmList,
        icon: Icons.storefront_outlined,
        label: 'UMKM',
      ),
      (
        route: AppRoutes.support,
        icon: Icons.person_outline_rounded,
        label: 'Bantuan',
      ),
    ];

    return SafeArea(
      top: false,
      child: Container(
        height: 64,
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        padding: const EdgeInsets.fromLTRB(8, 7, 8, 4),
        child: Row(
          children: [
            for (final item in items)
              Expanded(
                child: InkWell(
                  onTap: currentRoute == item.route
                      ? null
                      : () =>
                            Navigator.pushReplacementNamed(context, item.route),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.icon,
                        size: 22,
                        color: currentRoute == item.route
                            ? AppColors.accent
                            : AppColors.muted,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.label,
                        style: TextStyle(
                          color: currentRoute == item.route
                              ? AppColors.accent
                              : AppColors.muted,
                          fontSize: 10,
                          fontWeight: currentRoute == item.route
                              ? FontWeight.w700
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
