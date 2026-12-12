import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;
import 'package:nama_project/data/model/auth_api_model.dart';
import 'package:nama_project/data/model/cart_api_model.dart';
import 'package:nama_project/data/model/notification_api_model.dart';
import 'package:nama_project/data/model/order_api_model.dart';
import 'package:nama_project/data/services/api_client.dart';
import 'package:nama_project/data/services/auth_api_service.dart';
import 'package:nama_project/data/services/cart_api_service.dart';
import 'package:nama_project/data/services/device_api_service.dart';
import 'package:nama_project/data/services/fcm_service.dart';
import 'package:nama_project/data/services/notification_api_service.dart';
import 'package:nama_project/data/services/order_api_service.dart';
import 'package:nama_project/data/services/token_storage.dart';
import 'package:nama_project/domain/models/review.dart';

/// Penyimpanan token in-memory untuk pengujian tanpa SharedPreferences.
class FakeTokenStorage extends TokenStorage {
  String? _token;

  @override
  Future<void> saveToken(String token) async => _token = token;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> deleteToken() async => _token = null;
}

/// ApiClient dummy untuk memenuhi constructor service palsu tanpa membuka koneksi.
ApiClient _noopApiClient() => ApiClient(
  tokenStorage: FakeTokenStorage(),
  httpClient: http.Client(),
  baseUrl: 'http://localhost:0',
);

/// Service perangkat palsu tanpa jaringan.
class FakeDeviceApiService extends DeviceApiService {
  FakeDeviceApiService() : super(apiClient: _noopApiClient());

  final List<String> registeredIds = [];

  @override
  Future<void> registerDevice({
    required String deviceId,
    required String platform,
  }) async {
    registeredIds.add(deviceId);
  }

  @override
  Future<void> unregisterDevice(String deviceId) async {
    registeredIds.remove(deviceId);
  }
}

/// Service Auth palsu tanpa permintaan HTTP.
class FakeAuthApiService extends AuthApiService {
  FakeAuthApiService() : super(apiClient: _noopApiClient());

  @override
  Future<AuthResponseApiModel> login({
    required String phoneNumber,
    required String password,
  }) async {
    return const AuthResponseApiModel(
      token: 'fake-jwt-token',
      user: AuthUserApiModel(
        id: '1',
        name: 'Pengguna Uji',
        phoneNumber: '+6281234567890',
      ),
    );
  }

  @override
  Future<AuthResponseApiModel> register({
    required String name,
    required String phoneNumber,
    required String password,
  }) async {
    return AuthResponseApiModel(
      token: 'fake-jwt-token',
      user: AuthUserApiModel(
        id: '2',
        name: name,
        phoneNumber: phoneNumber,
      ),
    );
  }

  @override
  Future<AuthUserApiModel> me() async {
    return const AuthUserApiModel(
      id: '1',
      name: 'Pengguna Uji',
      phoneNumber: '+6281234567890',
    );
  }
}

/// Service keranjang palsu dengan penyimpanan lokal untuk pengujian.
class FakeCartApiService extends CartApiService {
  FakeCartApiService({
    List<CartItemApiModel> initialItems = const [],
    List<CartItemApiModel> menuCatalog = const [],
  }) : _items = List.of(initialItems),
       _menuCatalog = {
         for (final item in menuCatalog) item.menuId: item,
       },
       super(apiClient: _noopApiClient());

  final List<CartItemApiModel> _items;
  final Map<String, CartItemApiModel> _menuCatalog;
  int fetchCartCalls = 0;
  int addItemCalls = 0;
  int updateQuantityCalls = 0;
  final List<String> deletedMenuIds = [];
  int clearCartCalls = 0;

  List<CartItemApiModel> get items => List.unmodifiable(_items);

  @override
  Future<List<CartItemApiModel>> fetchCart() async {
    fetchCartCalls++;
    return List.of(_items);
  }

  @override
  Future<CartItemApiModel> addItem({
    required String menuId,
    required int quantity,
  }) async {
    addItemCalls++;
    final index = _items.indexWhere((item) => item.menuId == menuId);
    final catalogItem = _menuCatalog[menuId] ??
        (index == -1 ? null : _items[index]);
    if (catalogItem == null) {
      throw const ApiException(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Menu tidak ditemukan.',
      );
    }

    final next = catalogItem.copyWith(
      quantity: (index == -1 ? 0 : _items[index].quantity) + quantity,
    );
    if (index == -1) {
      _items.add(next);
    } else {
      _items[index] = next;
    }
    return next;
  }

  @override
  Future<CartItemApiModel> updateQuantity({
    required String menuId,
    required int quantity,
  }) async {
    updateQuantityCalls++;
    final index = _items.indexWhere((item) => item.menuId == menuId);
    if (index == -1) {
      throw const ApiException(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Item keranjang tidak ditemukan.',
      );
    }

    final updated = _items[index].copyWith(quantity: quantity);
    _items[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteItem(String menuId) async {
    deletedMenuIds.add(menuId);
    _items.removeWhere((item) => item.menuId == menuId);
  }

  @override
  Future<void> clearCart() async {
    clearCartCalls++;
    _items.clear();
  }
}

/// Service Order palsu tanpa permintaan HTTP.
class FakeOrderApiService extends OrderApiService {
  FakeOrderApiService({List<OrderApiModel>? orders})
    : _orders = orders ?? [],
      super(apiClient: _noopApiClient());

  final List<OrderApiModel> _orders;

  @override
  Future<List<OrderApiModel>> fetchOrders() async => List.of(_orders);

  @override
  Future<OrderApiModel> fetchOrder(String kode) async {
    for (final order in _orders) {
      if (order.id == kode) return order;
    }
    throw const ApiException(
      statusCode: 404,
      code: 'NOT_FOUND',
      message: 'Pesanan tidak ditemukan.',
    );
  }

  @override
  Future<OrderApiModel> createOrder({
    required Map<String, dynamic> payload,
  }) async {
    final deliveryMethod = payload['deliveryMethod'] as String;
    final paymentMethod = payload['paymentMethod'] as String;
    final deliveryFee = deliveryMethod == 'diantar' ? 5000 : 0;
    const subtotal = 18000;
    final created = OrderApiModel(
      id: 'CKB-99001',
      items: const [
        OrderItemApiModel(
          menuId: 'cart-test-item',
          title: 'Paket Ayam',
          merchantName: 'Dapur Uji',
          price: 18000,
          quantity: 1,
        ),
      ],
      deliveryMethod: deliveryMethod,
      deliveryAddress: payload['deliveryAddress'] as String?,
      paymentMethod: paymentMethod,
      paymentStatus: 'unpaid',
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      total: subtotal + deliveryFee,
      createdAt: DateTime(2026, 12, 11, 10),
      status: 'dikemas',
      deliveryLatitude: payload['deliveryLatitude'] as double?,
      deliveryLongitude: payload['deliveryLongitude'] as double?,
    );
    _orders.insert(0, created);
    return created;
  }

  @override
  Future<OrderApiModel> payOrder(String kode) async {
    return OrderApiModel(
      id: kode,
      items: const [
        OrderItemApiModel(
          menuId: 'cart-test-item',
          title: 'Paket Ayam',
          merchantName: 'Dapur Uji',
          price: 18000,
          quantity: 1,
        ),
      ],
      deliveryMethod: 'ambil_sendiri',
      deliveryAddress: null,
      paymentMethod: 'qris',
      paymentStatus: 'paid',
      subtotal: 18000,
      deliveryFee: 0,
      total: 18000,
      createdAt: DateTime(2026, 12, 11, 10),
      status: 'dikemas',
    );
  }

  @override
  Future<ReviewApiModel> createReview(
    String kode, {
    required int rating,
    required String comment,
    ReviewPhotoUpload? photo,
  }) async {
    final review = ReviewApiModel(
      id: 'REV-$kode',
      rating: rating,
      comment: comment,
      photoUrl: photo != null ? '/uploads/reviews/${photo.fileName}' : null,
      createdAt: DateTime(2026, 12, 12, 10),
    );
    _updateOrderReview(kode, review);
    return review;
  }

  @override
  Future<ReviewApiModel> updateReview(
    String kode, {
    required int rating,
    required String comment,
    ReviewPhotoUpload? photo,
    bool removePhoto = false,
  }) async {
    final existing = _findOrder(kode)?.review;
    final nextPhotoUrl = photo != null
        ? '/uploads/reviews/${photo.fileName}'
        : (removePhoto ? null : existing?.photoUrl);
    final review = ReviewApiModel(
      id: existing?.id ?? 'REV-$kode',
      rating: rating,
      comment: comment,
      photoUrl: nextPhotoUrl,
      createdAt: existing?.createdAt ?? DateTime(2026, 12, 12, 10),
    );
    _updateOrderReview(kode, review);
    return review;
  }

  @override
  Future<void> deleteReview(String kode) async {
    _updateOrderReview(kode, null);
  }

  OrderApiModel? _findOrder(String kode) {
    for (final order in _orders) {
      if (order.id == kode) return order;
    }
    return null;
  }

  void _updateOrderReview(String kode, ReviewApiModel? review) {
    final idx = _orders.indexWhere((o) => o.id == kode);
    if (idx == -1) return;
    final old = _orders[idx];
    _orders[idx] = OrderApiModel(
      id: old.id,
      items: old.items,
      deliveryMethod: old.deliveryMethod,
      deliveryAddress: old.deliveryAddress,
      paymentMethod: old.paymentMethod,
      paymentStatus: old.paymentStatus,
      subtotal: old.subtotal,
      deliveryFee: old.deliveryFee,
      total: old.total,
      createdAt: old.createdAt,
      status: old.status,
      review: review,
      deliveryLatitude: old.deliveryLatitude,
      deliveryLongitude: old.deliveryLongitude,
    );
  }
}

/// Service Notifikasi palsu tanpa permintaan HTTP.
class FakeNotificationApiService extends NotificationApiService {
  FakeNotificationApiService({List<AppNotificationApiModel>? initialStore})
    : store =
          initialStore ??
          [
            AppNotificationApiModel(
              id: '15',
              type: 'order_confirmed',
              title: 'Pesanan dikonfirmasi',
              body: 'Pesanan CKB-90214 berhasil dibuat.',
              relatedId: 'CKB-90214',
              isRead: false,
              createdAt: DateTime.parse('2026-12-10T10:00:00+07:00'),
            ),
            AppNotificationApiModel(
              id: '14',
              type: 'promo',
              title: 'Promo spesial',
              body: 'Diskon 25% hari ini.',
              relatedId: null,
              isRead: true,
              createdAt: DateTime.parse('2026-12-10T09:00:00+07:00'),
            ),
          ],
      super(apiClient: _noopApiClient());

  List<AppNotificationApiModel> store;

  @override
  Future<NotificationFeedApiModel> fetchNotifications({
    bool unreadOnly = false,
    String? type,
    int? after,
  }) async {
    final unreadCount = store.where((n) => !n.isRead).length;
    final items = unreadOnly
        ? store.where((n) => !n.isRead).toList()
        : List<AppNotificationApiModel>.from(store);
    return NotificationFeedApiModel(unreadCount: unreadCount, items: items);
  }

  @override
  Future<AppNotificationApiModel> markAsRead(String id) async {
    final index = store.indexWhere((n) => n.id == id);
    final old = store[index];
    final updated = AppNotificationApiModel(
      id: old.id,
      type: old.type,
      title: old.title,
      body: old.body,
      relatedId: old.relatedId,
      isRead: true,
      createdAt: old.createdAt,
    );
    store[index] = updated;
    return updated;
  }

  @override
  Future<void> markAllAsRead() async {
    store = store
        .map(
          (n) => AppNotificationApiModel(
            id: n.id,
            type: n.type,
            title: n.title,
            body: n.body,
            relatedId: n.relatedId,
            isRead: true,
            createdAt: n.createdAt,
          ),
        )
        .toList();
  }

  @override
  Future<void> deleteNotification(String id) async {
    store.removeWhere((n) => n.id == id);
  }
}

/// Service FCM palsu agar widget test berjalan tanpa inisialisasi Firebase.
class FakeFcmService extends FcmService {
  const FakeFcmService();

  @override
  Stream<String> get onFidRegistered => const Stream<String>.empty();

  @override
  Stream<RemoteMessage> get onForegroundMessage =>
      const Stream<RemoteMessage>.empty();

  @override
  Stream<RemoteMessage> get onMessageOpenedApp =>
      const Stream<RemoteMessage>.empty();

  @override
  Future<void> requestPermission() async {}

  @override
  Future<void> register() async {}

  @override
  Future<RemoteMessage?> getInitialMessage() async => null;
}
