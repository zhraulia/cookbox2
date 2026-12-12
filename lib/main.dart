import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/dependencies.dart';
import 'data/services/fcm_service.dart';
import 'firebase_options.dart';
import 'routing/app_routes.dart';
import 'ui/core/notification_coordinator.dart';
import 'ui/core/themes/app_colors.dart';
import 'ui/core/themes/app_text_styles.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: buildAppProviders(
        useRemoteCatalog: true,
        useRemoteFavorites: true,
      ),
      child: const _CookBoxApp(),
    );
  }
}

class _CookBoxApp extends StatefulWidget {
  const _CookBoxApp();

  @override
  State<_CookBoxApp> createState() => _CookBoxAppState();
}

class _CookBoxAppState extends State<_CookBoxApp> {
  @override
  void initState() {
    super.initState();
    // Jalankan inisialisasi koordinator FCM tanpa menahan render frame pertama.
    unawaited(context.read<NotificationCoordinator>().init());
  }

  @override
  Widget build(BuildContext context) {
    final coordinator = context.read<NotificationCoordinator>();

    return MaterialApp(
      navigatorKey: coordinator.navigatorKey,
      scaffoldMessengerKey: coordinator.messengerKey,
      navigatorObservers: [
        NotificationNavigatorObserver(coordinator: coordinator),
      ],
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
      initialRoute: AppRoutes.sessionCheck,
      onGenerateRoute: AppRoutes.onGenerateRoute,
      onUnknownRoute: AppRoutes.onUnknownRoute,
    );
  }
}
