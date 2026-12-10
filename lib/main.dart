    import 'dart:async';

    import 'package:firebase_core/firebase_core.dart';
    import 'package:firebase_messaging/firebase_messaging.dart';
    import 'package:flutter/material.dart';
    import 'package:provider/provider.dart';

    import 'firebase_options.dart';
    import 'providers/cart_provider.dart';
    import 'providers/favorites_provider.dart';
    import 'providers/login_provider.dart';
    import 'providers/order_provider.dart';
    import 'routes/app_routes.dart';
    import 'services/push_notification_service.dart';
    import 'theme/app_colors.dart';
    import 'theme/app_text_styles.dart';

    Future<void> main() async {
      WidgetsFlutterBinding.ensureInitialized();
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      // Jalankan init FCM tanpa menahan render frame pertama.
      unawaited(PushNotificationService.init());
      runApp(const MyApp());
    }

    class MyApp extends StatelessWidget {
      const MyApp({super.key});

      @override
      Widget build(BuildContext context) {
        return MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => LoginProvider()),
            ChangeNotifierProvider(create: (_) => FavoritesProvider()),
            // Provider keranjang untuk state lintas-screen.
            ChangeNotifierProvider(create: (_) => CartProvider()),
            // Provider pesanan untuk state status pesanan dan ulasan.
            ChangeNotifierProvider.value(value: OrderProvider.instance),
          ],
          child: MaterialApp(
            navigatorKey: appNavigatorKey,
            scaffoldMessengerKey: appMessengerKey,
            debugShowCheckedModeBanner: false,
            title: 'CookBox',
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: AppColors.primary,
                brightness: Brightness.light,
              ),
              scaffoldBackgroundColor: AppColors.background,
              textTheme: AppTextStyles.textTheme,
              useMaterial3: true,
            ),
            initialRoute: AppRoutes.login,
            onGenerateRoute: AppRoutes.onGenerateRoute,
            onUnknownRoute: AppRoutes.onUnknownRoute,
          ),
        );
      }
    }
