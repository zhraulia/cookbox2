import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

/// Handler top-level untuk pesan FCM yang datang saat aplikasi di background/terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('[FCM][Background] Pesan diterima: ${message.messageId}');
}

/// Service stateless murni pembungkus plugin [FirebaseMessaging].
/// Tidak menyimpan state UI, tidak memakai Navigator/SnackBar, dan tidak
/// bergantung pada Provider apa pun.
class FcmService {
  const FcmService();

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  /// Stream FID terbaru saat perangkat terdaftar di FCM.
  Stream<String> get onFidRegistered => _messaging.onRegistered;

  /// Stream pesan masuk saat aplikasi sedang terbuka di foreground.
  Stream<RemoteMessage> get onForegroundMessage => FirebaseMessaging.onMessage;

  /// Stream pesan yang dibuka pengguna saat aplikasi berada di background.
  Stream<RemoteMessage> get onMessageOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp;

  /// Meminta izin notifikasi dari sistem operasi.
  Future<void> requestPermission() async {
    await _messaging.requestPermission();
  }

  /// Memicu registrasi Firebase Installation ID (FID).
  Future<void> register() async {
    await _messaging.register();
  }

  /// Membaca pesan awal jika aplikasi dibuka dari kondisi terminated.
  Future<RemoteMessage?> getInitialMessage() {
    return _messaging.getInitialMessage();
  }
}
