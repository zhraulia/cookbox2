
import 'package:flutter/material.dart';

import '../models/delivery_location.dart';
import '../models/item.dart';
import '../models/order.dart';
import '../models/umkm.dart';
import '../models/promo_preference.dart';
import '../models/review.dart';

import '../screens/cart_checkout_screen.dart';
import '../screens/cart_screen.dart';
import '../screens/detail_menu_screen.dart';
import '../screens/home_screen.dart';
import '../screens/favorites_screen.dart';
import '../screens/location_picker_screen.dart';
import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import '../screens/session_check_screen.dart';
import '../screens/menu_catalog_screen.dart';
import '../screens/not_found_screen.dart';
import '../screens/notifications_screen.dart';
import '../screens/order_confirmation_screen.dart';
import '../screens/order_detail_screen.dart';
import '../screens/umkm_detail_screen.dart';
import '../screens/umkm_list_screen.dart';
import '../screens/order_status_screen.dart';
import '../screens/promo_preference_screen.dart';
import '../screens/review_screen.dart';
import '../screens/support_screen.dart';
import '../screens/add_report_screen.dart';

import '../theme/app_colors.dart';
import '../widgets/state_views.dart';

class AppRoutes {
  AppRoutes._();

  static const String sessionCheck = '/';
  static const String login = '/login';
  static const String register = '/register';

  static const String umkmList = '/umkm-list';
  static const String umkmDetail = '/umkm-detail';
  static const String promoForm = '/promo-form';

  static const String home = '/home';
  static const String menuCatalog = '/menu-catalog';
  static const String favorites = '/favorites';
  static const String detailMenu = '/detail-menu';

  static const String cart = '/cart';
  static const String checkout = '/checkout';
  static const String orderConfirmation = '/order-confirmation';

  static const String orders = '/orders';
  static const String orderDetail = '/order-detail';
  static const String notifications = '/notifications';
  static const String review = '/review';

  static const String support = '/support';
  static const String addReport = '/add-report';

  static const String locationPicker = '/location-picker';

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case sessionCheck:
        return MaterialPageRoute<void>(
          builder: (_) => const SessionCheckScreen(),
          settings: settings,
        );

      case login:
        return MaterialPageRoute<void>(
          builder: (_) => const LoginScreen(),
          settings: settings,
        );

      case register:
        return MaterialPageRoute<void>(
          builder: (_) => const RegisterScreen(),
          settings: settings,
        );

      case home:
        return MaterialPageRoute<void>(
          builder: (_) => const HomeScreen(),
          settings: settings,
        );

      case menuCatalog:
        return MaterialPageRoute<void>(
          builder: (_) => const MenuCatalogScreen(),
          settings: settings,
        );

      case favorites:
        return MaterialPageRoute<void>(
          builder: (_) => const FavoritesScreen(),
          settings: settings,
        );

      case detailMenu:
        final args = settings.arguments;
        if (args is Item) {
          return MaterialPageRoute<void>(
            builder: (_) => DetailMenuScreen(item: args),
            settings: settings,
          );
        }
        return null;

      case cart:
        return MaterialPageRoute<void>(
          builder: (_) => const CartScreen(),
          settings: settings,
        );

      case checkout:
        final args = settings.arguments;
        if (args is String) {
          return MaterialPageRoute<void>(
            builder: (_) => CartCheckoutScreen(merchantName: args),
            settings: settings,
          );
        }
        return MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            appBar: AppBar(
              title: const Text('Checkout'),
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.ink,
            ),
            body: ErrorView(
              message: 'Parameter UMKM tidak valid untuk checkout.',
              onRetry: () {
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                }
              },
            ),
          ),
          settings: settings,
        );

      case orderConfirmation:
        final args = settings.arguments;
        if (args is Order) {
          return MaterialPageRoute<void>(
            builder: (_) => OrderConfirmationScreen(order: args),
            settings: settings,
          );
        }
        return null;

      case orderDetail:
        final args = settings.arguments;
        if (args is String && args.trim().isNotEmpty) {
          return MaterialPageRoute<void>(
            builder: (_) => OrderDetailScreen(orderCode: args.trim()),
            settings: settings,
          );
        }
        return null;

      case umkmList:
        return MaterialPageRoute<void>(
          builder: (_) => const UmkmListScreen(),
          settings: settings,
        );

      case umkmDetail:
        final args = settings.arguments;
        if (args is Umkm) {
          return MaterialPageRoute<void>(
            builder: (_) => UmkmDetailScreen(umkm: args),
            settings: settings,
          );
        }
        return null;

      case promoForm:
        final args = settings.arguments;
        if (args is Umkm) {
          return MaterialPageRoute<PromoPreference>(
            builder: (_) => PromoPreferenceScreen(umkm: args),
            settings: settings,
          );
        }
        return null;

      case orders:
        return MaterialPageRoute<void>(
          builder: (_) => const OrderStatusScreen(),
          settings: settings,
        );

      case notifications:
        return MaterialPageRoute<void>(
          builder: (_) => const NotificationsScreen(),
          settings: settings,
        );

      case review:
        final args = settings.arguments;
        if (args is Order) {
          return MaterialPageRoute<Review>(
            builder: (_) => ReviewScreen(order: args),
            settings: settings,
          );
        }
        return null;

      case support:
        return MaterialPageRoute<void>(
          builder: (_) => const SupportScreen(),
          settings: settings,
        );

      case addReport:
        final args = settings.arguments;
        final category = args is String ? args : 'Pesanan';
        return MaterialPageRoute<dynamic>(
          builder: (_) => AddReportScreen(initialCategory: category),
          settings: settings,
        );

      case locationPicker:
        final args = settings.arguments;
        final initialLocation = args is DeliveryLocation ? args : null;
        return MaterialPageRoute<DeliveryLocation>(
          builder: (_) => LocationPickerScreen(
            initialLocation: initialLocation,
          ),
          settings: settings,
        );

      default:
        return null;
    }
  }

  static Route<dynamic> onUnknownRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      builder: (_) => NotFoundScreen(routeName: settings.name),
      settings: settings,
    );
  }
}
