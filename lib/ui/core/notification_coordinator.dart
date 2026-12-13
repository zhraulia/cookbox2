import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/item_repository.dart';
import '../../data/repositories/umkm_repository.dart';
import '../../data/services/fcm_service.dart';
import '../../routing/app_routes.dart';
import '../auth/view_models/login_viewmodel.dart';
import '../catalog/widgets/detail_menu_screen.dart';
import '../notifications/view_models/notification_viewmodel.dart';
import '../orders/view_models/order_status_viewmodel.dart';

/// Koordinator notifikasi pada lapisan UI (memisahkan navigasi & SnackBar
/// keluar dari lapisan Service).
class NotificationCoordinator {
  NotificationCoordinator({
    required this._fcmService,
    required this._authRepository,
    required this._notificationViewModel,
    this._orderStatusViewModel,
    this._umkmRepository,
    this._itemRepository,
    GlobalKey<NavigatorState>? navigatorKey,
    GlobalKey<ScaffoldMessengerState>? messengerKey,
  }) : navigatorKey = navigatorKey ?? GlobalKey<NavigatorState>(),
       messengerKey = messengerKey ?? GlobalKey<ScaffoldMessengerState>();

  final FcmService _fcmService;
  final AuthRepository _authRepository;
  final NotificationViewModel _notificationViewModel;
  final OrderStatusViewModel? _orderStatusViewModel;
  final UmkmRepository? _umkmRepository;
  final ItemRepository? _itemRepository;

  /// Key navigator global untuk navigasi dari tap notifikasi FCM.
  final GlobalKey<NavigatorState> navigatorKey;

  /// Key ScaffoldMessenger global untuk menampilkan SnackBar saat app di foreground.
  final GlobalKey<ScaffoldMessengerState> messengerKey;

  static const Duration _pendingNotificationTtl = Duration(minutes: 10);

  bool _initialized = false;
  Map<String, dynamic>? _pendingNotificationData;
  DateTime? _pendingNotificationSavedAt;
  StreamSubscription<String>? _registeredSub;
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onOpenedAppSub;
  Timer? _syncTimer;

  /// Menginisialisasi izin, pendaftaran FID, dan listener FCM untuk 3 kondisi app.
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      await _fcmService.requestPermission();
    } catch (e) {
      debugPrint('[FCM] Gagal meminta izin notifikasi: $e');
    }

    _registeredSub ??= _fcmService.onFidRegistered.listen(
      (fid) {
        debugPrint('[FCM] FID: $fid');
        unawaited(_authRepository.onFidReceived(fid));
      },
      onError: (Object error) {
        debugPrint('[FCM] Error pada stream onRegistered: $error');
      },
    );

    try {
      await _fcmService.register();
    } catch (e) {
      debugPrint('[FCM] Gagal memanggil register(): $e');
    }

    _onMessageSub ??= _fcmService.onForegroundMessage.listen(
      _handleForegroundMessage,
    );

    _onOpenedAppSub ??= _fcmService.onMessageOpenedApp.listen(
      (message) => handleNotificationTap(message.data),
    );

    _syncTimer ??= Timer.periodic(const Duration(seconds: 10), (_) {
      if (!_isLoggedIn()) return;
      unawaited(_notificationViewModel.refreshUnreadCount());
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final initialMessage = await _fcmService.getInitialMessage();
        if (initialMessage != null) {
          handleNotificationTap(initialMessage.data);
        }
      } catch (e) {
        debugPrint('[FCM] Gagal membaca getInitialMessage(): $e');
      }
    });
  }

  /// Memetakan payload `data` notifikasi ke layar tujuan yang sesuai.
  void handleNotificationTap(Map<String, dynamic> data) {
    if (data.isEmpty) {
      debugPrint('[FCM] Data notifikasi kosong, tidak ada navigasi.');
      return;
    }

    final type = data['type']?.toString() ?? '';
    final relatedId = (data['relatedId'] ?? data['umkmId'])?.toString() ?? '';
    final notificationId = data['notificationId']?.toString() ?? '';

    if (type.isEmpty) {
      debugPrint('[FCM] Tipe notifikasi kosong, tidak ada navigasi.');
      return;
    }

    const routableTypes = {
      'order_confirmed',
      'payment',
      'order_status',
      'promo',
      'umkm_update',
      'report_reply',
    };
    if (!routableTypes.contains(type)) {
      _navigateForType(
        type,
        relatedId,
        notificationId,
        promoTitle: data['title']?.toString(),
        promoBody: data['body']?.toString(),
      );
      return;
    }

    if (type == 'promo' && relatedId.trim().isEmpty) {
      _navigateForType(
        type,
        relatedId,
        notificationId,
        promoTitle: data['title']?.toString(),
        promoBody: data['body']?.toString(),
      );
      return;
    }

    if (_isLoggedIn()) {
      _navigateForType(
        type,
        relatedId,
        notificationId,
        promoTitle: data['title']?.toString(),
        promoBody: data['body']?.toString(),
      );
    } else {
      _pendingNotificationData = Map<String, dynamic>.from(data);
      _pendingNotificationSavedAt = DateTime.now();
      debugPrint(
        '[FCM] Belum login, tujuan notifikasi disimpan sebagai pending.',
      );
    }
  }

  /// Menjalankan navigasi notifikasi yang sempat tertunda setelah user tiba di beranda.
  void consumePendingNotification() {
    final pending = _pendingNotificationData;
    final savedAt = _pendingNotificationSavedAt;
    if (pending == null || savedAt == null) return;

    if (DateTime.now().difference(savedAt) > _pendingNotificationTtl) {
      _pendingNotificationData = null;
      _pendingNotificationSavedAt = null;
      return;
    }

    if (!_isLoggedIn()) return;

    final dataCopy = Map<String, dynamic>.from(pending);
    _pendingNotificationData = null;
    _pendingNotificationSavedAt = null;

    handleNotificationTap(dataCopy);
  }

  bool _isLoggedIn() {
    if (_authRepository.currentUser != null) return true;
    try {
      final context = navigatorKey.currentContext;
      if (context == null) return false;
      return context.read<LoginViewModel>().currentUser != null;
    } catch (_) {
      return false;
    }
  }

  void _navigateForType(
    String type,
    String relatedId,
    String notificationId, {
    String? promoTitle,
    String? promoBody,
  }) {
    switch (type) {
      case 'order_confirmed':
      case 'payment':
      case 'order_status':
        unawaited(_orderStatusViewModel?.refreshOrdersFromNotification());
        if (relatedId.isNotEmpty) {
          debugPrint(
            '[FCM] Membuka detail pesanan $relatedId '
            '(type=$type, notificationId=$notificationId).',
          );
          navigatorKey.currentState?.pushNamed(
            AppRoutes.orderDetail,
            arguments: relatedId,
          );
        } else {
          debugPrint(
            '[FCM] relatedId kosong, membuka daftar pesanan '
            '(type=$type, notificationId=$notificationId).',
          );
          navigatorKey.currentState?.pushNamed(AppRoutes.orders);
        }
        break;
      case 'promo':
        if (relatedId.isEmpty) {
          messengerKey.currentState?.showSnackBar(
            const SnackBar(content: Text('Data tidak ditemukan.')),
          );
          break;
        }
        final item = _itemRepository?.getCachedItems().where(
          (candidate) => candidate.id == relatedId,
        );
        final cachedItem = item?.isNotEmpty == true ? item!.first : null;
        navigatorKey.currentState?.pushNamed(
          AppRoutes.detailMenu,
          arguments: PromoMenuArguments(
            menuId: relatedId,
            title: promoTitle,
            body: promoBody,
            cachedItem: cachedItem,
          ),
        );
        break;
      case 'umkm_update':
        final umkm = relatedId.isNotEmpty
            ? _umkmRepository?.findById(relatedId)
            : null;
        if (umkm != null) {
          debugPrint(
            '[FCM] Membuka detail UMKM ${umkm.id} '
            '(type=$type, notificationId=$notificationId).',
          );
          navigatorKey.currentState?.pushNamed(
            AppRoutes.umkmDetail,
            arguments: umkm,
          );
        } else {
          debugPrint(
            '[FCM] UMKM tidak ditemukan atau relatedId kosong ($relatedId), '
            'membuka daftar UMKM (type=$type, notificationId=$notificationId).',
          );
          navigatorKey.currentState?.pushNamed(AppRoutes.umkmList);
        }
        break;
      case 'report_reply':
        if (relatedId.trim().isEmpty) {
          messengerKey.currentState?.showSnackBar(
            const SnackBar(content: Text('Kode laporan tidak ditemukan.')),
          );
        } else {
          navigatorKey.currentState?.pushNamed(
            AppRoutes.reportDetail,
            arguments: relatedId,
          );
        }
        break;
      default:
        debugPrint(
          '[FCM] Tipe notifikasi "$type" belum memiliki rute tujuan '
          '(relatedId=$relatedId, notificationId=$notificationId).',
        );
        break;
    }
  }

  /// Tipe notifikasi FCM yang memicu auto-refresh daftar pesanan di foreground.
  static const Set<String> orderRefreshTypes = {
    'order_status',
    'order_confirmed',
    'payment',
  };

  /// Menangani pesan FCM yang tiba saat aplikasi berada di foreground.
  @visibleForTesting
  void handleForegroundMessage(RemoteMessage message) {
    _handleForegroundMessage(message);
  }

  void _handleForegroundMessage(RemoteMessage message) {
    unawaited(_notificationViewModel.refreshUnreadCount());

    final type = message.data['type']?.toString() ?? '';
    if (orderRefreshTypes.contains(type) && _orderStatusViewModel != null) {
      unawaited(_orderStatusViewModel.refreshOrdersFromNotification());
    }

    final title =
        message.notification?.title ??
        message.data['title']?.toString() ??
        'Notifikasi Baru';
    final body =
        message.notification?.body ?? message.data['body']?.toString() ?? '';
    final text = body.isEmpty ? title : '$title — $body';

    final messenger = messengerKey.currentState;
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

  void dispose() {
    _syncTimer?.cancel();
    _registeredSub?.cancel();
    _onMessageSub?.cancel();
    _onOpenedAppSub?.cancel();
  }
}

/// Observer navigasi untuk memicu [NotificationCoordinator.consumePendingNotification]
/// saat pengguna tiba di beranda.
class NotificationNavigatorObserver extends NavigatorObserver {
  NotificationNavigatorObserver({required this.coordinator});

  final NotificationCoordinator coordinator;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    if (route.settings.name == AppRoutes.home) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => coordinator.consumePendingNotification(),
      );
    }
  }
}
