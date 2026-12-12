import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:nama_project/config/dependencies.dart';
import 'package:nama_project/data/model/order_api_model.dart';
import 'package:nama_project/data/repositories/auth_repository.dart';
import 'package:nama_project/data/repositories/cart_repository.dart';
import 'package:nama_project/data/repositories/order_repository.dart';
import 'package:nama_project/domain/models/auth_user.dart';
import 'package:nama_project/routing/app_routes.dart';
import 'package:nama_project/ui/auth/view_models/login_viewmodel.dart';
import 'package:nama_project/ui/core/notification_coordinator.dart';
import 'package:nama_project/ui/orders/view_models/order_detail_viewmodel.dart';
import 'package:nama_project/ui/orders/widgets/order_detail_screen.dart';

import '../../testing/fakes/fake_services.dart';

OrderApiModel _sampleOrderDto() {
  return OrderApiModel(
    id: 'CKB-91642',
    items: const [
      OrderItemApiModel(
        menuId: '1',
        title: 'Ayam Geprek Sambal Korek',
        merchantName: 'Dapur Bu Tini',
        price: 18000,
        quantity: 2,
      ),
      OrderItemApiModel(
        menuId: '2',
        title: 'Es Teh Manis',
        merchantName: 'Dapur Bu Tini',
        price: 5000,
        quantity: 1,
      ),
    ],
    deliveryMethod: 'diantar',
    deliveryAddress: 'Kost Bougenville No. 12, Padang',
    paymentMethod: 'qris',
    paymentStatus: 'unpaid',
    subtotal: 41000,
    deliveryFee: 5000,
    total: 46000,
    createdAt: DateTime(2026, 12, 11, 10),
    status: 'dikemas',
  );
}

void main() {
  testWidgets(
    'OrderDetailScreen menampilkan seluruh item, rincian biaya, dan status bayar',
    (tester) async {
      final orderRepo = OrderRepository(
        apiService: FakeOrderApiService(orders: [_sampleOrderDto()]),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ...buildAppProviders(
              orderRepository: orderRepo,
              notificationApiService: FakeNotificationApiService(),
              fcmService: const FakeFcmService(),
            ),
            ChangeNotifierProvider<OrderDetailViewModel>(
              create: (_) => OrderDetailViewModel(
                orderCode: 'CKB-91642',
                orderRepository: orderRepo,
              ),
            ),
          ],
          child: const MaterialApp(home: OrderDetailScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('#CKB-91642'), findsOneWidget);
      expect(find.text('Ayam Geprek Sambal Korek'), findsOneWidget);
      expect(find.text('Es Teh Manis'), findsOneWidget);
      expect(find.text('Belum Dibayar'), findsOneWidget);
      expect(find.text('Rp 41.000'), findsOneWidget);
      expect(find.text('Rp 5.000'), findsWidgets);
      expect(find.text('Rp 46.000'), findsOneWidget);
    },
  );

  testWidgets(
    'OrderDetailScreen menampilkan pesan saat pesanan 404 tidak ditemukan',
    (tester) async {
      final orderRepo = OrderRepository(
        apiService: FakeOrderApiService(orders: [_sampleOrderDto()]),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ...buildAppProviders(
              orderRepository: orderRepo,
              notificationApiService: FakeNotificationApiService(),
              fcmService: const FakeFcmService(),
            ),
            ChangeNotifierProvider<OrderDetailViewModel>(
              create: (_) => OrderDetailViewModel(
                orderCode: 'CKB-00000',
                orderRepository: orderRepo,
              ),
            ),
          ],
          child: const MaterialApp(home: OrderDetailScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pesanan tidak ditemukan.'), findsOneWidget);
    },
  );

  testWidgets(
    'NotificationCoordinator.handleNotificationTap membuka OrderDetailScreen saat sudah login',
    (tester) async {
      final authRepo = AuthRepository(
        authApiService: FakeAuthApiService(),
        tokenStorage: FakeTokenStorage(),
        deviceApiService: FakeDeviceApiService(),
      );
      final loginVm =
          LoginViewModel(
            authRepository: authRepo,
            cartRepository: CartRepository(apiService: FakeCartApiService()),
          )..setUser(
            const AuthUser(
              id: '3',
              name: 'Pengguna Uji',
              phoneNumber: '+628123450001',
            ),
          );
      final orderRepo = OrderRepository(
        apiService: FakeOrderApiService(orders: [_sampleOrderDto()]),
      );
      final navigatorKey = GlobalKey<NavigatorState>();

      await tester.pumpWidget(
        MultiProvider(
          providers: buildAppProviders(
            authRepository: authRepo,
            loginViewModel: loginVm,
            orderRepository: orderRepo,
            notificationApiService: FakeNotificationApiService(),
            fcmService: const FakeFcmService(),
            navigatorKey: navigatorKey,
          ),
          child: Builder(
            builder: (context) => MaterialApp(
              navigatorKey: navigatorKey,
              home: const Scaffold(body: Text('Beranda')),
              onGenerateRoute: AppRoutes.onGenerateRoute,
              onUnknownRoute: AppRoutes.onUnknownRoute,
            ),
          ),
        ),
      );

      final ctx = tester.element(find.text('Beranda'));
      ctx.read<NotificationCoordinator>().handleNotificationTap(const {
        'type': 'order_confirmed',
        'relatedId': 'CKB-91642',
        'notificationId': '10',
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(OrderDetailScreen), findsOneWidget);
      expect(find.text('Detail Pesanan CKB-91642'), findsOneWidget);
    },
  );
}
