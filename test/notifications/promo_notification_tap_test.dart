import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:nama_project/config/dependencies.dart';
import 'package:nama_project/data/repositories/auth_repository.dart';
import 'package:nama_project/data/repositories/cart_repository.dart';
import 'package:nama_project/domain/models/auth_user.dart';
import 'package:nama_project/routing/app_routes.dart';
import 'package:nama_project/ui/auth/view_models/login_viewmodel.dart';
import 'package:nama_project/ui/catalog/widgets/detail_menu_screen.dart';
import 'package:nama_project/ui/core/notification_coordinator.dart';
import 'package:nama_project/ui/umkm/widgets/umkm_detail_screen.dart';

import '../../testing/fakes/fake_services.dart';

Future<BuildContext> _pumpTestApp(
  WidgetTester tester,
  GlobalKey<NavigatorState> navigatorKey,
  GlobalKey<ScaffoldMessengerState> messengerKey,
) async {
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

  await tester.pumpWidget(
    MultiProvider(
      providers: buildAppProviders(
        authRepository: authRepo,
        loginViewModel: loginVm,
        notificationApiService: FakeNotificationApiService(),
        fcmService: const FakeFcmService(),
        navigatorKey: navigatorKey,
        messengerKey: messengerKey,
      ),
      child: Builder(
        builder: (context) => MaterialApp(
          navigatorKey: navigatorKey,
          scaffoldMessengerKey: messengerKey,
          home: const Scaffold(body: Text('Beranda')),
          onGenerateRoute: AppRoutes.onGenerateRoute,
          onUnknownRoute: AppRoutes.onUnknownRoute,
        ),
      ),
    ),
  );

  return tester.element(find.text('Beranda'));
}

void main() {
  testWidgets(
    'NotificationCoordinator.handleNotificationTap promo membuka DetailMenuScreen',
    (tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      final messengerKey = GlobalKey<ScaffoldMessengerState>();
      final ctx = await _pumpTestApp(tester, navigatorKey, messengerKey);

      ctx.read<NotificationCoordinator>().handleNotificationTap(const {
        'type': 'promo',
        'relatedId': '1',
        'notificationId': '21',
        'title': 'Diskon paket masak 25%',
        'body': 'Dapur Bu Tini sedang memberi diskon paket masak 25%.',
      });
      await tester.pumpAndSettle();

      expect(find.byType(DetailMenuScreen), findsOneWidget);
      expect(find.text('Ayam Geprek Sambal Korek'), findsOneWidget);
      expect(find.text('Promo'), findsOneWidget);
      expect(find.text('Diskon paket masak 25%'), findsOneWidget);
    },
  );

  testWidgets(
    'NotificationCoordinator.handleNotificationTap umkm_update mendukung key umkmId',
    (tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      final messengerKey = GlobalKey<ScaffoldMessengerState>();
      final ctx = await _pumpTestApp(tester, navigatorKey, messengerKey);

      ctx.read<NotificationCoordinator>().handleNotificationTap(const {
        'type': 'umkm_update',
        'umkmId': 'umkm-2',
      });
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));

      expect(find.byType(UmkmDetailScreen), findsOneWidget);
      expect(find.text('Pasar Segar Bu Sari'), findsOneWidget);
    },
  );

  testWidgets(
    'NotificationCoordinator.handleNotificationTap promo dengan id tidak dikenal menampilkan data tidak ditemukan',
    (tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      final messengerKey = GlobalKey<ScaffoldMessengerState>();
      final ctx = await _pumpTestApp(tester, navigatorKey, messengerKey);

      ctx.read<NotificationCoordinator>().handleNotificationTap(const {
        'type': 'promo',
        'relatedId': 'tidak-ada',
      });
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('Data tidak ditemukan.'), findsOneWidget);
    },
  );

  testWidgets(
    'NotificationCoordinator.handleNotificationTap promo dengan relatedId kosong tidak crash',
    (tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      final messengerKey = GlobalKey<ScaffoldMessengerState>();
      final ctx = await _pumpTestApp(tester, navigatorKey, messengerKey);

      ctx.read<NotificationCoordinator>().handleNotificationTap(const {
        'type': 'promo',
        'relatedId': '',
      });
      await tester.pump();

      expect(find.text('Data tidak ditemukan.'), findsOneWidget);
    },
  );
}
