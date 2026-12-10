import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../firebase_options.dart';
import '../routes/app_routes.dart';
import 'device_registration_service.dart';

/// Key navigator global untuk navigasi dari tap notifikasi FCM.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// Key ScaffoldMessenger global untuk menampilkan SnackBar saat app di foreground.
final GlobalKey<ScaffoldMessengerState> appMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// Handler top-level untuk pesan FCM yang datang saat aplikasi di background/terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Isolate background berjalan terpisah, jadi Firebase perlu diinisialisasi ulang.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  debugPrint('[FCM][Background] Pesan diterima: ${message.messageId}');
}

/// Memetakan payload `data` notifikasi ke layar tujuan yang sesuai.
void handleNotificationTap(Map<String, dynamic> data) {
  if (data.isEmpty) {
    debugPrint('[FCM] Data notifikasi kosong, tidak ada navigasi.');
    return;
  }

  final type = data['type']?.toString() ?? '';
  final relatedId = data['relatedId']?.toString() ?? '';
  final notificationId = data['notificationId']?.toString() ?? '';

  if (type.isEmpty) {
    debugPrint('[FCM] Tipe notifikasi kosong, tidak ada navigasi.');
    return;
  }

  switch (type) {
    case 'order_confirmed':
    case 'payment':
    case 'order_status':
      // OrderConfirmationScreen tidak aman dipakai ulang dari notifikasi karena
      // tombolnya menghapus seluruh stack navigasi ke beranda, jadi arahkan ke AppRoutes.orders.
      debugPrint(
        '[FCM] Membuka daftar pesanan '
        '(type=$type, relatedId=$relatedId, notificationId=$notificationId).',
      );
      appNavigatorKey.currentState?.pushNamed(AppRoutes.orders);
      break;
    default:
      // Anggota modul lain dapat menambahkan case rute masing-masing di sini
      // (misalnya promo -> detailMenu, umkm_update -> umkmDetail, report_reply -> support).
      debugPrint(
        '[FCM] Tipe notifikasi "$type" belum memiliki rute tujuan '
        '(relatedId=$relatedId, notificationId=$notificationId).',
      );
      break;
  }
}

/// Layanan singleton pengelola Firebase Cloud Messaging (FCM) di sisi Flutter.
class PushNotificationService {
  PushNotificationService._();

  /// Instance singleton [PushNotificationService].
  static final PushNotificationService instance = PushNotificationService._();

  bool _initialized = false;
  String? _currentFid;
  StreamSubscription<String>? _registeredSub;
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onOpenedAppSub;

  /// Firebase Installation ID (FID) terbaru yang diterima dari `onRegistered`.
  static String? get currentFid => instance._currentFid;

  /// Menginisialisasi izin, registrasi FID, dan listener FCM untuk 3 kondisi app.
  static Future<void> init() => instance._init();

  Future<void> _init() async {
    if (_initialized) return;
    _initialized = true;

    final messaging = FirebaseMessaging.instance;

    try {
      await messaging.requestPermission();
    } catch (e) {
      debugPrint('[FCM] Gagal meminta izin notifikasi: $e');
    }

    // Dengarkan stream onRegistered terlebih dahulu sebelum memanggil register().
    _registeredSub ??= messaging.onRegistered.listen(
      (fid) {
        _currentFid = fid;
        debugPrint('[FCM] FID: $fid');
        unawaited(DeviceRegistrationService.instance.onFidReceived(fid));
      },
      onError: (Object error) {
        debugPrint('[FCM] Error pada stream onRegistered: $error');
      },
    );

    try {
      await messaging.register();
    } catch (e) {
      debugPrint('[FCM] Gagal memanggil register(): $e');
    }

    // Kondisi 1: Foreground — tampilkan SnackBar dengan tombol aksi "Buka".
    _onMessageSub ??= FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Kondisi 2: Background — pengguna menekan notifikasi saat app di latar.
    _onOpenedAppSub ??= FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => handleNotificationTap(message.data),
    );

    // Kondisi 3: Terminated — cek pesan pembuka setelah frame pertama siap.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final initialMessage = await messaging.getInitialMessage();
        if (initialMessage != null) {
          handleNotificationTap(initialMessage.data);
        }
      } catch (e) {
        debugPrint('[FCM] Gagal membaca getInitialMessage(): $e');
      }
    });
  }

  void _handleForegroundMessage(RemoteMessage message) {
    final title = message.notification?.title ??
        message.data['title']?.toString() ??
        'Notifikasi Baru';
    final body = message.notification?.body ??
        message.data['body']?.toString() ??
        '';
    final text = body.isEmpty ? title : '$title — $body';

    final messenger = appMessengerKey.currentState;
    if (messenger == null) {
      debugPrint('[FCM][Foreground] $text');
      return;
    }

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Buka',
            onPressed: () => handleNotificationTap(message.data),
          ),
        ),
      );
  }
}
