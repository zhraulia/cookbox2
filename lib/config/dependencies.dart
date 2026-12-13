import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../config/api_config.dart';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/cart_repository.dart';
import '../data/repositories/faq_repository.dart';
import '../data/repositories/favorites_repository.dart';
import '../data/repositories/item_repository.dart';
import '../data/repositories/location_repository.dart';
import '../data/repositories/notification_repository.dart';
import '../data/repositories/order_repository.dart';
import '../data/repositories/promo_repository.dart';
import '../data/repositories/umkm_repository.dart';
import '../data/services/api_client.dart';
import '../data/services/auth_api_service.dart';
import '../data/services/cart_api_service.dart';
import '../data/services/device_api_service.dart';
import '../data/services/follow_api_service.dart';
import '../data/services/fcm_service.dart';
import '../data/services/location_service.dart';
import '../data/services/notification_api_service.dart';
import '../data/services/order_api_service.dart';
import '../data/services/support_api_service.dart';
import '../data/services/token_storage.dart';
import '../ui/auth/view_models/login_viewmodel.dart';
import '../ui/catalog/view_models/favorites_viewmodel.dart';
import '../ui/core/notification_coordinator.dart';
import '../ui/notifications/view_models/notification_viewmodel.dart';
import '../ui/orders/view_models/cart_viewmodel.dart';
import '../ui/orders/view_models/order_status_viewmodel.dart';

/// Client HTTP khusus untuk API Platform UMKM (`ApiConfig.platformBaseUrl`, port 8081).
class PlatformApiClient extends ApiClient {
  PlatformApiClient({required super.tokenStorage, required super.httpClient})
    : super(baseUrl: ApiConfig.platformBaseUrl);
}

/// Composition root terpusat untuk Dependency Injection (Service -> Repository
/// -> ViewModel -> UI Coordinator) menggunakan [MultiProvider].
///
/// Seluruh dependensi opsional dapat diganti dengan fake/mock saat pengujian.
List<SingleChildWidget> buildAppProviders({
  TokenStorage? tokenStorage,
  http.Client? httpClient,
  ApiClient? apiClient,
  PlatformApiClient? platformApiClient,
  AuthApiService? authApiService,
  CartApiService? cartApiService,
  DeviceApiService? deviceApiService,
  FollowApiService? followApiService,
  OrderApiService? orderApiService,
  NotificationApiService? notificationApiService,
  LocationService? locationService,
  FcmService? fcmService,
  AuthRepository? authRepository,
  ItemRepository? itemRepository,
  FavoritesRepository? favoritesRepository,
  CartRepository? cartRepository,
  OrderRepository? orderRepository,
  UmkmRepository? umkmRepository,
  PromoRepository? promoRepository,
  NotificationRepository? notificationRepository,
  FaqRepository? faqRepository,
  LocationRepository? locationRepository,
  LoginViewModel? loginViewModel,
  FavoritesViewModel? favoritesViewModel,
  CartViewModel? cartViewModel,
  OrderStatusViewModel? orderStatusViewModel,
  NotificationViewModel? notificationViewModel,
  bool useRemoteCatalog = false,
  bool useRemoteFavorites = false,
  bool includeSeedOrders = false,
  GlobalKey<NavigatorState>? navigatorKey,
  GlobalKey<ScaffoldMessengerState>? messengerKey,
}) {
  return [
    // =========================================================================
    // 1. DATA SERVICES (Stateless wrappers untuk HTTP, storage, GPS, FCM)
    // =========================================================================
    Provider<TokenStorage>(create: (_) => tokenStorage ?? const TokenStorage()),
    Provider<http.Client>(
      create: (_) => httpClient ?? http.Client(),
      dispose: (_, client) {
        if (httpClient == null) client.close();
      },
    ),
    Provider<ApiClient>(
      create: (context) =>
          apiClient ??
          ApiClient(
            tokenStorage: context.read<TokenStorage>(),
            httpClient: context.read<http.Client>(),
          ),
    ),
    Provider<PlatformApiClient>(
      create: (context) =>
          platformApiClient ??
          PlatformApiClient(
            tokenStorage: context.read<TokenStorage>(),
            httpClient: context.read<http.Client>(),
          ),
    ),
    Provider<AuthApiService>(
      create: (context) =>
          authApiService ??
          AuthApiService(apiClient: context.read<ApiClient>()),
    ),
    Provider<CartApiService>(
      create: (context) =>
          cartApiService ??
          CartApiService(apiClient: context.read<ApiClient>()),
    ),
    Provider<DeviceApiService>(
      create: (context) =>
          deviceApiService ??
          DeviceApiService(apiClient: context.read<ApiClient>()),
    ),
    Provider<FollowApiService>(
      create: (context) =>
          followApiService ??
          FollowApiService(apiClient: context.read<ApiClient>()),
    ),
    Provider<OrderApiService>(
      create: (context) =>
          orderApiService ??
          OrderApiService(apiClient: context.read<ApiClient>()),
    ),
    Provider<SupportApiService>(
      create: (context) =>
          SupportApiService(apiClient: context.read<ApiClient>()),
    ),
    Provider<NotificationApiService>(
      create: (context) =>
          notificationApiService ??
          NotificationApiService(apiClient: context.read<ApiClient>()),
    ),
    Provider<LocationService>(
      create: (context) =>
          locationService ??
          LocationService(httpClient: context.read<http.Client>()),
    ),
    Provider<FcmService>(create: (_) => fcmService ?? const FcmService()),

    // =========================================================================
    // 2. DATA REPOSITORIES (Single Source of Truth, terisolasi satu sama lain)
    // =========================================================================
    Provider<AuthRepository>(
      create: (context) =>
          authRepository ??
          AuthRepository(
            authApiService: context.read<AuthApiService>(),
            tokenStorage: context.read<TokenStorage>(),
            deviceApiService: context.read<DeviceApiService>(),
          ),
    ),
    Provider<ItemRepository>(
      create: (context) =>
          itemRepository ??
          ItemRepository(
            platformApiClient: useRemoteCatalog
                ? context.read<PlatformApiClient>()
                : null,
          ),
    ),
    Provider<FavoritesRepository>(
      create: (context) =>
          favoritesRepository ??
          FavoritesRepository(
            apiClient: useRemoteFavorites ? context.read<ApiClient>() : null,
          ),
    ),
    Provider<CartRepository>(
      create: (context) =>
          cartRepository ??
          CartRepository(apiService: context.read<CartApiService>()),
    ),
    Provider<OrderRepository>(
      create: (context) =>
          orderRepository ??
          OrderRepository(
            apiService: context.read<OrderApiService>(),
            includeSeedOrders: includeSeedOrders,
          ),
    ),
    Provider<UmkmRepository>(create: (_) => umkmRepository ?? UmkmRepository()),
    Provider<PromoRepository>(
      create: (_) => promoRepository ?? PromoRepository(),
    ),
    Provider<NotificationRepository>(
      create: (context) =>
          notificationRepository ??
          NotificationRepository(
            apiService: context.read<NotificationApiService>(),
          ),
    ),
    Provider<FaqRepository>(
      create: (context) =>
          faqRepository ??
          FaqRepository(apiService: context.read<SupportApiService>()),
    ),
    Provider<LocationRepository>(
      create: (context) =>
          locationRepository ??
          LocationRepository(locationService: context.read<LocationService>()),
    ),

    // =========================================================================
    // 3. APP-SCOPED VIEWMODELS (State bersama lintas layar)
    // =========================================================================
    if (loginViewModel != null)
      ChangeNotifierProvider<LoginViewModel>.value(value: loginViewModel)
    else
      ChangeNotifierProvider<LoginViewModel>(
        create: (context) => LoginViewModel(
          authRepository: context.read<AuthRepository>(),
          cartRepository: context.read<CartRepository>(),
        ),
      ),
    if (favoritesViewModel != null)
      ChangeNotifierProvider<FavoritesViewModel>.value(
        value: favoritesViewModel,
      )
    else
      ChangeNotifierProvider<FavoritesViewModel>(
        create: (context) => FavoritesViewModel(
          favoritesRepository: context.read<FavoritesRepository>(),
          itemRepository: context.read<ItemRepository>(),
        ),
      ),
    if (cartViewModel != null)
      ChangeNotifierProvider<CartViewModel>.value(value: cartViewModel)
    else
      ChangeNotifierProvider<CartViewModel>(
        create: (context) =>
            CartViewModel(cartRepository: context.read<CartRepository>()),
      ),
    if (orderStatusViewModel != null)
      ChangeNotifierProvider<OrderStatusViewModel>.value(
        value: orderStatusViewModel,
      )
    else
      ChangeNotifierProvider<OrderStatusViewModel>(
        create: (context) => OrderStatusViewModel(
          orderRepository: context.read<OrderRepository>(),
          itemRepository: context.read<ItemRepository>(),
        ),
      ),
    if (notificationViewModel != null)
      ChangeNotifierProvider<NotificationViewModel>.value(
        value: notificationViewModel,
      )
    else
      ChangeNotifierProvider<NotificationViewModel>(
        create: (context) => NotificationViewModel(
          repository: context.read<NotificationRepository>(),
        ),
      ),

    // =========================================================================
    // 4. UI COORDINATOR (Navigasi & SnackBar FCM pada lapisan UI)
    // =========================================================================
    Provider<NotificationCoordinator>(
      create: (context) => NotificationCoordinator(
        fcmService: context.read<FcmService>(),
        authRepository: context.read<AuthRepository>(),
        notificationViewModel: context.read<NotificationViewModel>(),
        orderStatusViewModel: context.read<OrderStatusViewModel>(),
        umkmRepository: context.read<UmkmRepository>(),
        itemRepository: context.read<ItemRepository>(),
        navigatorKey: navigatorKey,
        messengerKey: messengerKey,
      ),
      dispose: (_, coordinator) => coordinator.dispose(),
    ),
  ];
}
