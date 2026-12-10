import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nama_project/data/auth_service.dart';
import 'package:nama_project/models/auth_user.dart';
import 'package:nama_project/providers/favorites_provider.dart';
import 'package:nama_project/providers/login_provider.dart';
import 'package:nama_project/routes/app_routes.dart';
import 'package:nama_project/screens/login_screen.dart';

/// AuthService palsu untuk pengujian tanpa permintaan HTTP maupun TokenStorage.
class FakeAuthService extends AuthService {
  @override
  Future<AuthResult> login({
    required String phoneNumber,
    required String password,
  }) async {
    return const AuthResult(
      token: 'fake-jwt-token',
      user: AuthUser(
        id: '1',
        name: 'Pengguna Uji',
        phoneNumber: '+6281234567890',
      ),
    );
  }
}

void main() {
  setUp(() {
    // Siapkan mock SharedPreferences agar TokenStorage tidak gagal di test.
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('login form validates phone and password', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<LoginProvider>(
        create: (_) => LoginProvider(),
        child: const MaterialApp(
          home: LoginScreen(),
        ),
      ),
    );

    expect(find.text('Masuk ke CookBox'), findsOneWidget);
    expect(find.text('Lanjut sebagai Pengunjung'), findsNothing);

    // Gunakan widgetWithText(FilledButton, ...) agar tidak ambigu dengan teks lain.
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
        providers: [
          ChangeNotifierProvider<LoginProvider>(
            create: (_) => LoginProvider(authService: FakeAuthService()),
          ),
          ChangeNotifierProvider<FavoritesProvider>(
            create: (_) => FavoritesProvider(),
          ),
        ],
        child: const MaterialApp(
          home: LoginScreen(),
          onGenerateRoute: AppRoutes.onGenerateRoute,
          onUnknownRoute: AppRoutes.onUnknownRoute,
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField).first, '81234567890');
    await tester.enterText(find.byType(TextFormField).last, 'password123');
    // Gunakan widgetWithText(FilledButton, ...) agar tidak ambigu dengan teks lain.
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle(const Duration(seconds: 5));

    expect(find.text('Paket Bahan Terlaris'), findsOneWidget);
  });
}
