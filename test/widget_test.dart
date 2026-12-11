import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nama_project/config/dependencies.dart';
import 'package:nama_project/routing/app_routes.dart';
import 'package:nama_project/ui/auth/widgets/login_screen.dart';

import '../testing/fakes/fake_services.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('login form validates phone and password', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: buildAppProviders(
          tokenStorage: FakeTokenStorage(),
          authApiService: FakeAuthApiService(),
          deviceApiService: FakeDeviceApiService(),
          notificationApiService: FakeNotificationApiService(),
          fcmService: const FakeFcmService(),
        ),
        child: const MaterialApp(home: LoginScreen()),
      ),
    );

    expect(find.text('Masuk ke CookBox'), findsOneWidget);
    expect(find.text('Lanjut sebagai Pengunjung'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pump();

    expect(find.text('Nomor HP wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
  });

  testWidgets('successful login opens home screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: buildAppProviders(
          tokenStorage: FakeTokenStorage(),
          authApiService: FakeAuthApiService(),
          deviceApiService: FakeDeviceApiService(),
          notificationApiService: FakeNotificationApiService(),
          fcmService: const FakeFcmService(),
        ),
        child: MaterialApp(
          home: const LoginScreen(),
          onGenerateRoute: AppRoutes.onGenerateRoute,
          onUnknownRoute: AppRoutes.onUnknownRoute,
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField).first, '81234567890');
    await tester.enterText(find.byType(TextFormField).last, 'password123');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle(const Duration(seconds: 5));

    expect(find.text('Paket Bahan Terlaris'), findsOneWidget);
  });
}
