import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/faq_repository.dart';
import '../data/repositories/item_repository.dart';
import '../data/repositories/location_repository.dart';
import '../data/repositories/order_repository.dart';
import '../data/repositories/promo_repository.dart';
import '../data/repositories/umkm_repository.dart';
import '../data/services/follow_api_service.dart';
import '../domain/models/delivery_location.dart';
import '../domain/models/item.dart';
import '../domain/models/order.dart';
import '../domain/models/promo_preference.dart';
import '../domain/models/review.dart';
import '../domain/models/umkm.dart';
import '../ui/auth/view_models/session_check_viewmodel.dart';
import '../ui/auth/widgets/login_screen.dart';
import '../ui/auth/widgets/profile_screen.dart';
import '../ui/auth/widgets/register_screen.dart';
import '../ui/auth/widgets/session_check_screen.dart';
import '../ui/catalog/view_models/home_viewmodel.dart';
import '../ui/catalog/view_models/menu_catalog_viewmodel.dart';
import '../ui/catalog/widgets/detail_menu_screen.dart';
import '../ui/catalog/widgets/favorites_screen.dart';
import '../ui/catalog/widgets/home_screen.dart';
import '../ui/catalog/widgets/menu_catalog_screen.dart';
import '../ui/core/themes/app_colors.dart';
import '../ui/core/widgets/not_found_screen.dart';
import '../ui/core/widgets/state_views.dart';
import '../ui/notifications/widgets/notifications_screen.dart';
import '../ui/orders/view_models/cart_checkout_viewmodel.dart';
import '../ui/orders/view_models/location_picker_viewmodel.dart';
import '../ui/orders/view_models/order_detail_viewmodel.dart';
import '../ui/orders/view_models/review_viewmodel.dart';
import '../ui/orders/widgets/cart_checkout_screen.dart';
import '../ui/orders/widgets/cart_screen.dart';
import '../ui/orders/widgets/location_picker_screen.dart';
import '../ui/orders/widgets/order_confirmation_screen.dart';
import '../ui/orders/widgets/order_detail_screen.dart';
import '../ui/orders/widgets/order_status_screen.dart';
import '../ui/orders/widgets/review_screen.dart';
import '../ui/support/view_models/add_report_viewmodel.dart';
import '../ui/support/view_models/support_viewmodel.dart';
import '../ui/support/widgets/add_report_screen.dart';
import '../ui/support/widgets/report_detail_screen.dart';
import '../ui/support/widgets/support_screen.dart';
import '../ui/umkm/view_models/promo_preference_viewmodel.dart';
import '../ui/umkm/view_models/umkm_detail_viewmodel.dart';
import '../ui/umkm/view_models/umkm_list_viewmodel.dart';
import '../ui/umkm/widgets/promo_preference_screen.dart';
import '../ui/umkm/widgets/umkm_detail_screen.dart';
import '../ui/umkm/widgets/umkm_list_screen.dart';

/// Konfigurasi rute aplikasi sekaligus penyuntikan ViewModel per-layar lewat
/// [ChangeNotifierProvider] agar tiap layar menerima dependensinya secara bersih.
class AppRoutes {
  AppRoutes._();

  static const String sessionCheck = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String profile = '/profile';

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
  static const String reportDetail = '/report-detail';

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case sessionCheck:
        return MaterialPageRoute<void>(
          builder: (_) => ChangeNotifierProvider<SessionCheckViewModel>(
            create: (context) => SessionCheckViewModel(
              authRepository: context.read<AuthRepository>(),
            ),
            child: const SessionCheckScreen(),
          ),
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

      case profile:
        return MaterialPageRoute<void>(
          builder: (_) => const ProfileScreen(),
          settings: settings,
        );

      case home:
        return MaterialPageRoute<void>(
          builder: (_) => ChangeNotifierProvider<HomeViewModel>(
            create: (context) =>
                HomeViewModel(itemRepository: context.read<ItemRepository>()),
            child: const HomeScreen(),
          ),
          settings: settings,
        );

      case menuCatalog:
        return MaterialPageRoute<void>(
          builder: (_) => ChangeNotifierProvider<MenuCatalogViewModel>(
            create: (context) => MenuCatalogViewModel(
              itemRepository: context.read<ItemRepository>(),
            ),
            child: const MenuCatalogScreen(),
          ),
          settings: settings,
        );

      case favorites:
        return MaterialPageRoute<void>(
          builder: (_) => const FavoritesScreen(),
          settings: settings,
        );

      case detailMenu:
        final args = settings.arguments;
        if (args is PromoMenuArguments) {
          final cachedItem = args.cachedItem;
          if (cachedItem != null) {
            return MaterialPageRoute<void>(
              builder: (_) => DetailMenuScreen(
                item: cachedItem,
                promoTitle: args.title,
                promoBody: args.body,
              ),
              settings: settings,
            );
          }
          return MaterialPageRoute<void>(
            builder: (context) => RemoteDetailMenuScreen(
              menuId: args.menuId,
              itemRepository: context.read<ItemRepository>(),
              promoTitle: args.title,
              promoBody: args.body,
            ),
            settings: settings,
          );
        }
        if (args is Item) {
          return MaterialPageRoute<void>(
            builder: (_) => DetailMenuScreen(item: args),
            settings: settings,
          );
        }
        if (args is String && args.trim().isNotEmpty) {
          return MaterialPageRoute<void>(
            builder: (context) => RemoteDetailMenuScreen(
              menuId: args,
              itemRepository: context.read<ItemRepository>(),
            ),
            settings: settings,
          );
        }
        if (args is String) {
          return MaterialPageRoute<void>(
            builder: (_) => const Scaffold(
              body: EmptyView(message: 'Data tidak ditemukan.'),
            ),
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
            builder: (_) => ChangeNotifierProvider<CartCheckoutViewModel>(
              create: (context) => CartCheckoutViewModel(
                orderRepository: context.read<OrderRepository>(),
              ),
              child: CartCheckoutScreen(merchantName: args),
            ),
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
          final orderCode = args.trim();
          return MaterialPageRoute<void>(
            builder: (_) => ChangeNotifierProvider<OrderDetailViewModel>(
              create: (context) => OrderDetailViewModel(
                orderCode: orderCode,
                orderRepository: context.read<OrderRepository>(),
                itemRepository: context.read<ItemRepository>(),
              ),
              child: const OrderDetailScreen(),
            ),
            settings: settings,
          );
        }
        return null;

      case umkmList:
        return MaterialPageRoute<void>(
          builder: (_) => ChangeNotifierProvider<UmkmListViewModel>(
            create: (context) => UmkmListViewModel(
              umkmRepository: context.read<UmkmRepository>(),
              promoRepository: context.read<PromoRepository>(),
              locationRepository: context.read<LocationRepository>(),
              followApiService: context.read<FollowApiService>(),
            ),
            child: const UmkmListScreen(),
          ),
          settings: settings,
        );

      case umkmDetail:
        final args = settings.arguments;
        if (args is Umkm) {
          return MaterialPageRoute<void>(
            builder: (_) => ChangeNotifierProvider<UmkmDetailViewModel>(
              create: (context) =>
                  UmkmDetailViewModel(
                      umkm: args,
                      itemRepository: context.read<ItemRepository>(),
                      locationRepository: context.read<LocationRepository>(),
                    )
                    ..loadMenusCommand.execute()
                    ..loadDistanceCommand.execute(),
              child: const UmkmDetailScreen(),
            ),
            settings: settings,
          );
        }
        return null;

      case promoForm:
        final args = settings.arguments;
        if (args is Umkm) {
          return MaterialPageRoute<PromoPreference>(
            builder: (_) => ChangeNotifierProvider<PromoPreferenceViewModel>(
              create: (_) => PromoPreferenceViewModel(umkm: args),
              child: const PromoPreferenceScreen(),
            ),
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
            builder: (_) => ChangeNotifierProvider<ReviewViewModel>(
              create: (context) => ReviewViewModel(
                order: args,
                orderRepository: context.read<OrderRepository>(),
              ),
              child: const ReviewScreen(),
            ),
            settings: settings,
          );
        }
        return null;

      case support:
        return MaterialPageRoute<void>(
          builder: (_) => ChangeNotifierProvider<SupportViewModel>(
            create: (context) =>
                SupportViewModel(faqRepository: context.read<FaqRepository>())
                  ..loadData(),
            child: const SupportScreen(),
          ),
          settings: settings,
        );

      case addReport:
        final args = settings.arguments;
        final category = args is String ? args : 'Pesanan & Pengiriman Bahan';
        return MaterialPageRoute<dynamic>(
          builder: (_) => ChangeNotifierProvider<AddReportViewModel>(
            create: (context) => AddReportViewModel(
              faqRepository: context.read<FaqRepository>(),
              initialCategory: category,
            ),
            child: const AddReportScreen(),
          ),
          settings: settings,
        );

      case locationPicker:
        final args = settings.arguments;
        final initialLocation = args is DeliveryLocation ? args : null;
        return MaterialPageRoute<DeliveryLocation>(
          builder: (_) => ChangeNotifierProvider<LocationPickerViewModel>(
            create: (context) => LocationPickerViewModel(
              locationRepository: context.read<LocationRepository>(),
              initialLocation: initialLocation,
            ),
            child: const LocationPickerScreen(),
          ),
          settings: settings,
        );

      case reportDetail:
        final args = settings.arguments;
        if (args is String && args.trim().isNotEmpty) {
          return MaterialPageRoute<void>(
            builder: (context) => ReportDetailScreen(
              reportId: args.trim(),
              faqRepository: context.read<FaqRepository>(),
            ),
            settings: settings,
          );
        }
        return null;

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
