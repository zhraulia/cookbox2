import '../../domain/models/cart_item.dart';
import '../../domain/models/item.dart';
import '../../domain/models/order.dart';
import '../../domain/models/review.dart';
import '../../utils/order_labels.dart';
import '../model/order_api_model.dart';
import '../services/order_api_service.dart';

/// Repository Single Source of Truth untuk data pesanan.
/// Membungkus [OrderApiService] dan cache pesanan lokal secara terisolasi
/// tanpa bergantung pada Repository lain (tidak mengimpor `ItemRepository`).
class OrderRepository {
  OrderRepository({
    required this._apiService,
    this.includeSeedOrders = false,
  }) : _orders = includeSeedOrders ? _buildSeedOrders() : <Order>[];

  final OrderApiService _apiService;
  final bool includeSeedOrders;
  List<Order> _orders;

  /// Mengembalikan snapshot daftar pesanan di cache repository saat ini.
  List<Order> getCachedOrders() => List.unmodifiable(_orders);

  /// Mengambil daftar pesanan dari server via [OrderApiService] lalu
  /// memetakannya menjadi domain model [Order] dan memperbarui cache.
  Future<List<Order>> fetchOrders({bool simulateError = false}) async {
    if (simulateError) {
      throw Exception('Gagal memuat daftar pesanan.');
    }

    final dtos = await _apiService.fetchOrders();
    final serverOrders = dtos.map((dto) => dto.toDomain()).toList();

    if (includeSeedOrders) {
      final serverIds = serverOrders.map((o) => o.id).toSet();
      final remainingSeeds = _buildSeedOrders()
          .where((o) => !serverIds.contains(o.id))
          .toList();
      _orders = [...serverOrders, ...remainingSeeds];
    } else {
      _orders = serverOrders;
    }

    return List.unmodifiable(_orders);
  }

  /// Mengambil detail satu pesanan dari server berdasarkan [kode].
  Future<Order> fetchOrderByCode(String kode) async {
    final dto = await _apiService.fetchOrder(kode);
    return dto.toDomain();
  }

  /// Membuat pesanan baru lewat API, menyimpan hasilnya ke cache, lalu
  /// mengembalikan domain model [Order].
  Future<Order> createOrder({
    required List<CartItem> items,
    required String deliveryMethodLabel,
    required String paymentMethodLabel,
    String? address,
    double? latitude,
    double? longitude,
  }) async {
    final deliveryMethod = deliveryMethodToApi(deliveryMethodLabel);
    final paymentMethod = paymentMethodToApi(paymentMethodLabel);

    final request = CreateOrderRequestApiModel(
      deliveryMethod: deliveryMethod,
      paymentMethod: paymentMethod,
      items: items
          .map(
            (e) => CreateOrderItemApiModel(
              menuId: e.item.id,
              quantity: e.quantity,
            ),
          )
          .toList(),
      deliveryAddress: address,
      deliveryLatitude: latitude,
      deliveryLongitude: longitude,
    );

    final dto = await _apiService.createOrder(payload: request.toJson());
    final created = dto.toDomain();
    upsertCachedOrder(created);
    return created;
  }

  /// Mengonfirmasi pembayaran pesanan lewat API dan memperbarui cache lokal.
  Future<Order> payOrder(String kode) async {
    final dto = await _apiService.payOrder(kode);
    final paid = dto.toDomain();
    upsertCachedOrder(paid);
    return paid;
  }

  /// Membuat ulasan baru lewat `POST /orders/{kode}/review` lalu sinkron ke cache.
  Future<Review> createReview({
    required String orderCode,
    required int rating,
    required String comment,
    ReviewPhotoUpload? photo,
  }) async {
    final dto = await _apiService.createReview(
      orderCode,
      rating: rating,
      comment: comment,
      photo: photo,
    );
    final review = dto.toDomain();
    _setCachedReviewIfPresent(orderCode, review);
    return review;
  }

  /// Memperbarui ulasan yang sudah ada lewat `PUT /orders/{kode}/review` lalu sinkron ke cache.
  Future<Review> updateReview({
    required String orderCode,
    required int rating,
    required String comment,
    ReviewPhotoUpload? photo,
    bool removePhoto = false,
  }) async {
    final dto = await _apiService.updateReview(
      orderCode,
      rating: rating,
      comment: comment,
      photo: photo,
      removePhoto: removePhoto,
    );
    final review = dto.toDomain();
    _setCachedReviewIfPresent(orderCode, review);
    return review;
  }

  /// Menghapus ulasan lewat `DELETE /orders/{kode}/review` lalu sinkron ke cache.
  Future<void> deleteReview(String orderCode) async {
    await _apiService.deleteReview(orderCode);
    _clearCachedReviewIfPresent(orderCode);
  }

  void _setCachedReviewIfPresent(String orderId, Review review) {
    final index = _orders.indexWhere((order) => order.id == orderId);
    if (index == -1) return;
    _orders[index] = _orders[index].copyWith(review: review);
  }

  void _clearCachedReviewIfPresent(String orderId) {
    final index = _orders.indexWhere((order) => order.id == orderId);
    if (index == -1) return;
    _orders[index] = _orders[index].copyWith(removeReview: true);
  }

  /// Menyisipkan atau memperbarui satu pesanan pada cache lokal.
  void upsertCachedOrder(Order order) {
    _orders.removeWhere((existing) => existing.id == order.id);
    _orders.insert(0, order);
  }

  /// Memperbarui status pesanan pada cache lokal.
  Order updateOrderStatus(String orderId, OrderStatus newStatus) {
    final index = _orders.indexWhere((order) => order.id == orderId);
    if (index == -1) {
      throw ArgumentError.value(orderId, 'orderId', 'Pesanan tidak ditemukan.');
    }
    final updated = _orders[index].copyWith(status: newStatus);
    _orders[index] = updated;
    return updated;
  }

  /// Menambahkan atau memperbarui ulasan pada pesanan di cache lokal.
  Order addReview(String orderId, Review review) {
    final index = _orders.indexWhere((order) => order.id == orderId);
    if (index == -1) {
      throw ArgumentError.value(orderId, 'orderId', 'Pesanan tidak ditemukan.');
    }
    final updated = _orders[index].copyWith(review: review);
    _orders[index] = updated;
    return updated;
  }

  /// Menghapus ulasan dari pesanan di cache lokal.
  Order removeReview(String orderId) {
    final index = _orders.indexWhere((order) => order.id == orderId);
    if (index == -1) {
      throw ArgumentError.value(orderId, 'orderId', 'Pesanan tidak ditemukan.');
    }
    final updated = _orders[index].copyWith(removeReview: true);
    _orders[index] = updated;
    return updated;
  }

  /// Snapshot pesanan awal (mandiri tanpa mengimpor `ItemRepository`).
  static List<Order> _buildSeedOrders() {
    const ayamGeprekSnapshot = Item(
      id: '1',
      title: 'Ayam Geprek Sambal Korek',
      subtitle: 'Ayam, sambal korek, nasi',
      description: 'Paket ayam geprek dengan sambal korek.',
      merchantName: 'Dapur Bu Tini',
      category: 'Paket Masak',
      imageUrl:
          'https://images.unsplash.com/photo-1547592180-85f173990554?auto=format&fit=crop&w=900&q=85',
      price: 18000,
      rating: 4.9,
    );
    const kangkungSnapshot = Item(
      id: '2',
      title: 'Cah Kangkung Terasi',
      subtitle: 'Kangkung segar, bumbu terasi',
      description: 'Sayur segar siap dimasak.',
      merchantName: 'Pasar Segar Bu Sari',
      category: 'Segar',
      imageUrl:
          'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=900&q=85',
      price: 8500,
      rating: 4.7,
    );

    return [
      Order(
        id: 'CKB-90214',
        items: const [CartItem(item: ayamGeprekSnapshot, quantity: 1)],
        deliveryMethod: 'Antar ke Alamat',
        deliveryAddress: 'Kost Bougenville No. 12, Padang',
        paymentMethod: 'QRIS',
        subtotal: 18000,
        deliveryFee: 0,
        total: 18000,
        status: OrderStatus.dikemas,
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
      ),
      Order(
        id: 'CKB-90188',
        items: const [CartItem(item: kangkungSnapshot, quantity: 2)],
        deliveryMethod: 'Antar ke Alamat',
        deliveryAddress: 'Kost Bougenville No. 12, Padang',
        paymentMethod: 'Transfer Bank',
        subtotal: 17000,
        deliveryFee: 0,
        total: 17000,
        status: OrderStatus.dikirim,
        createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      ),
      Order(
        id: 'CKB-89945',
        items: const [CartItem(item: ayamGeprekSnapshot, quantity: 1)],
        deliveryMethod: 'Ambil di UMKM',
        deliveryAddress: 'Ambil Sendiri',
        paymentMethod: 'Tunai',
        subtotal: 18000,
        deliveryFee: 0,
        total: 18000,
        status: OrderStatus.selesai,
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
      Order(
        id: 'CKB-89753',
        items: const [CartItem(item: kangkungSnapshot, quantity: 1)],
        deliveryMethod: 'Antar ke Alamat',
        deliveryAddress: 'Kost Bougenville No. 12, Padang',
        paymentMethod: 'QRIS',
        subtotal: 8500,
        deliveryFee: 0,
        total: 8500,
        status: OrderStatus.selesai,
        review: Review(
          id: 'REV-89753',
          rating: 5,
          comment:
              'Sayurannya masih sangat segar dan bumbunya pas banget. Cocok buat anak kos!',
          createdAt: DateTime.now().subtract(const Duration(days: 4)),
        ),
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
      ),
    ];
  }
}
