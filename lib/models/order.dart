import '../data/item_repository.dart';
import '../utils/formatters.dart';
import '../utils/order_labels.dart';
import 'cart_item.dart';
import 'item.dart';
import 'review.dart';

/// Status alur pesanan: Dikemas, Dikirim, atau Selesai.
enum OrderStatus {
  dikemas('Dikemas'),
  dikirim('Dikirim'),
  selesai('Selesai');

  final String label;
  const OrderStatus(this.label);
}

// Snapshot pesanan yang diteruskan ke halaman konfirmasi dan status pesanan.
class Order {
  final String id;
  final List<CartItem> items;
  final String deliveryMethod;
  final String deliveryAddress;
  final String paymentMethod;
  final String paymentStatus;
  final int subtotal;
  final int deliveryFee;
  final int total;
  final DateTime createdAt;
  final OrderStatus status;
  final Review? review;
  // Koordinat GPS lokasi pengantaran (nullable)
  final double? deliveryLatitude;
  final double? deliveryLongitude;

  Order({
    String? id,
    required List<CartItem> items,
    required this.deliveryMethod,
    required this.deliveryAddress,
    required this.paymentMethod,
    this.paymentStatus = 'unpaid',
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    DateTime? createdAt,
    this.status = OrderStatus.dikemas,
    this.review,
    this.deliveryLatitude,
    this.deliveryLongitude,
  }) : id = id ?? DateTime.now().millisecondsSinceEpoch.toString(),
       items = List.unmodifiable(items),
       createdAt = createdAt ?? DateTime.now();

  /// Memeriksa apakah pesanan ini sudah diberi ulasan.
  bool get isReviewed => review != null;

  String get totalLabel => AppFormatters.rupiah(total);

  /// Membuat salinan Order dengan atribut yang diperbarui.
  Order copyWith({
    String? id,
    List<CartItem>? items,
    String? deliveryMethod,
    String? deliveryAddress,
    String? paymentMethod,
    String? paymentStatus,
    int? subtotal,
    int? deliveryFee,
    int? total,
    DateTime? createdAt,
    OrderStatus? status,
    Review? review,
    bool removeReview = false,
    double? deliveryLatitude,
    double? deliveryLongitude,
  }) {
    return Order(
      id: id ?? this.id,
      items: items ?? this.items,
      deliveryMethod: deliveryMethod ?? this.deliveryMethod,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      subtotal: subtotal ?? this.subtotal,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      total: total ?? this.total,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      review: removeReview ? null : (review ?? this.review),
      deliveryLatitude: deliveryLatitude ?? this.deliveryLatitude,
      deliveryLongitude: deliveryLongitude ?? this.deliveryLongitude,
    );
  }

  /// Memetakan satu objek JSON pesanan dari API ke model [Order].
  factory Order.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? '';
    if (id.isEmpty) {
      throw const FormatException('Field id pesanan tidak boleh kosong.');
    }

    final rawItems = json['items'];
    if (rawItems is! List<dynamic>) {
      throw const FormatException('Field items pesanan harus berupa List.');
    }

    final items = rawItems.map((raw) {
      if (raw is! Map<String, dynamic>) {
        throw const FormatException('Item pesanan harus berupa objek JSON.');
      }
      final menuId = raw['menuId']?.toString() ?? '';
      final title = raw['title']?.toString() ?? '';
      final merchantName = raw['merchantName']?.toString() ?? '';
      final price = (raw['price'] as num?)?.toInt();
      final quantity = (raw['quantity'] as num).toInt();

      // Jika menu tersedia di katalog lokal, gunakan agar imageUrl & detail terisi.
      Item? matchedItem;
      for (final sample in ItemRepository.sampleItems) {
        if (sample.id == menuId) {
          matchedItem = sample;
          break;
        }
      }

      final item = matchedItem ??
          Item(
            id: menuId,
            title: title,
            subtitle: '',
            description: '',
            merchantName: merchantName,
            category: '',
            price: price,
          );

      return CartItem(item: item, quantity: quantity);
    }).toList();

    Review? parsedReview;
    final rawReview = json['review'];
    if (rawReview is Map<String, dynamic>) {
      parsedReview = Review(
        id: rawReview['id']?.toString() ?? '',
        rating: (rawReview['rating'] as num).toInt(),
        comment: rawReview['comment']?.toString() ?? '',
        createdAt: DateTime.parse(rawReview['createdAt'] as String),
      );
    }

    return Order(
      id: id,
      items: items,
      deliveryMethod: deliveryMethodFromApi(json['deliveryMethod'] as String),
      deliveryAddress: (json['deliveryAddress'] as String?) ?? 'Ambil di UMKM',
      paymentMethod: paymentMethodFromApi(json['paymentMethod'] as String),
      paymentStatus: json['paymentStatus']?.toString() ?? 'unpaid',
      subtotal: (json['subtotal'] as num).toInt(),
      deliveryFee: (json['deliveryFee'] as num).toInt(),
      total: (json['total'] as num).toInt(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      status: OrderStatus.values.byName(json['status'] as String),
      review: parsedReview,
      deliveryLatitude: (json['deliveryLatitude'] as num?)?.toDouble(),
      deliveryLongitude: (json['deliveryLongitude'] as num?)?.toDouble(),
    );
  }
}
