import '../../domain/models/cart_item.dart';
import '../../domain/models/item.dart';
import '../../domain/models/order.dart';
import '../../domain/models/review.dart';
import '../../utils/json_helpers.dart';
import '../../utils/order_labels.dart';

/// DTO satu baris item pesanan pada request `POST /orders`.
class CreateOrderItemApiModel {
  const CreateOrderItemApiModel({required this.menuId, required this.quantity});

  final String menuId;
  final int quantity;

  Map<String, dynamic> toJson() => {'menuId': menuId, 'quantity': quantity};
}

/// DTO payload request `POST /orders`.
class CreateOrderRequestApiModel {
  const CreateOrderRequestApiModel({
    required this.deliveryMethod,
    required this.paymentMethod,
    required this.items,
    this.deliveryAddress,
    this.deliveryLatitude,
    this.deliveryLongitude,
  });

  final String deliveryMethod;
  final String paymentMethod;
  final List<CreateOrderItemApiModel> items;
  final String? deliveryAddress;
  final double? deliveryLatitude;
  final double? deliveryLongitude;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'deliveryMethod': deliveryMethod,
      'paymentMethod': paymentMethod,
      'items': items.map((e) => e.toJson()).toList(),
    };
    if (deliveryMethod == 'diantar') {
      map['deliveryAddress'] = deliveryAddress;
      map['deliveryLatitude'] = deliveryLatitude;
      map['deliveryLongitude'] = deliveryLongitude;
    }
    return map;
  }
}

/// DTO satu baris item pesanan dari API `/orders`.
class OrderItemApiModel {
  const OrderItemApiModel({
    required this.menuId,
    required this.title,
    required this.merchantName,
    required this.price,
    required this.quantity,
  });

  final String menuId;
  final String title;
  final String merchantName;
  final int? price;
  final int quantity;

  factory OrderItemApiModel.fromJson(Map<String, dynamic> json) {
    return OrderItemApiModel(
      menuId: json['menuId']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      merchantName: json['merchantName']?.toString() ?? '',
      price: JsonHelpers.optionalInt(json, 'price'),
      quantity: JsonHelpers.requireInt(json, 'quantity'),
    );
  }

  Map<String, dynamic> toJson() => {
    'menuId': menuId,
    'title': title,
    'merchantName': merchantName,
    'price': price,
    'quantity': quantity,
  };

  CartItem toDomain() {
    return CartItem(
      item: Item(
        id: menuId,
        title: title,
        subtitle: '',
        description: '',
        merchantName: merchantName,
        category: '',
        price: price,
      ),
      quantity: quantity,
    );
  }
}

/// DTO ulasan pesanan dari API `/orders`.
class ReviewApiModel {
  const ReviewApiModel({
    required this.id,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.photoUrl,
  });

  final String id;
  final int rating;
  final String comment;
  final DateTime createdAt;
  final String? photoUrl;

  factory ReviewApiModel.fromJson(Map<String, dynamic> json) {
    final rawPhotoUrl = json['photoUrl']?.toString().trim();
    return ReviewApiModel(
      id: json['id']?.toString() ?? '',
      rating: JsonHelpers.requireInt(json, 'rating'),
      comment: json['comment']?.toString() ?? '',
      photoUrl: (rawPhotoUrl == null || rawPhotoUrl.isEmpty)
          ? null
          : rawPhotoUrl,
      createdAt: JsonHelpers.requireDateTime(json, 'createdAt'),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'rating': rating,
    'comment': comment,
    'photoUrl': photoUrl,
    'createdAt': createdAt.toIso8601String(),
  };

  Review toDomain() {
    return Review(
      id: id,
      rating: rating,
      comment: comment,
      photoUrl: photoUrl,
      createdAt: createdAt,
    );
  }
}

/// DTO objek pesanan dari API `/orders`.
class OrderApiModel {
  const OrderApiModel({
    required this.id,
    required this.items,
    required this.deliveryMethod,
    required this.deliveryAddress,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.createdAt,
    required this.status,
    this.review,
    this.deliveryLatitude,
    this.deliveryLongitude,
  });

  final String id;
  final List<OrderItemApiModel> items;
  final String deliveryMethod;
  final String? deliveryAddress;
  final String paymentMethod;
  final String paymentStatus;
  final int subtotal;
  final int deliveryFee;
  final int total;
  final DateTime createdAt;
  final String status;
  final ReviewApiModel? review;
  final double? deliveryLatitude;
  final double? deliveryLongitude;

  factory OrderApiModel.fromJson(Map<String, dynamic> json) {
    final id = JsonHelpers.requireString(json, 'id');

    final rawItems = json['items'];
    if (rawItems is! List<dynamic>) {
      throw const FormatException('Field items pesanan harus berupa List.');
    }

    final items = rawItems.map((raw) {
      if (raw is! Map<String, dynamic>) {
        throw const FormatException('Item pesanan harus berupa objek JSON.');
      }
      return OrderItemApiModel.fromJson(raw);
    }).toList();

    final rawReview = json['review'];
    final review = rawReview is Map<String, dynamic>
        ? ReviewApiModel.fromJson(rawReview)
        : null;

    return OrderApiModel(
      id: id,
      items: items,
      deliveryMethod: JsonHelpers.requireString(json, 'deliveryMethod'),
      deliveryAddress: json['deliveryAddress']?.toString(),
      paymentMethod: JsonHelpers.requireString(json, 'paymentMethod'),
      paymentStatus: json['paymentStatus']?.toString() ?? 'unpaid',
      subtotal: JsonHelpers.requireInt(json, 'subtotal'),
      deliveryFee: JsonHelpers.requireInt(json, 'deliveryFee'),
      total: JsonHelpers.requireInt(json, 'total'),
      createdAt: JsonHelpers.requireDateTime(json, 'createdAt'),
      status: JsonHelpers.requireString(json, 'status'),
      review: review,
      deliveryLatitude: JsonHelpers.optionalDouble(json, 'deliveryLatitude'),
      deliveryLongitude: JsonHelpers.optionalDouble(json, 'deliveryLongitude'),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'items': items.map((e) => e.toJson()).toList(),
    'deliveryMethod': deliveryMethod,
    'deliveryAddress': deliveryAddress,
    'paymentMethod': paymentMethod,
    'paymentStatus': paymentStatus,
    'subtotal': subtotal,
    'deliveryFee': deliveryFee,
    'total': total,
    'createdAt': createdAt.toIso8601String(),
    'status': status,
    'review': review?.toJson(),
    'deliveryLatitude': deliveryLatitude,
    'deliveryLongitude': deliveryLongitude,
  };

  /// Memetakan DTO API menjadi domain model [Order] dengan validasi status aman.
  Order toDomain() {
    final parsedStatus = OrderStatus.values.where((s) => s.name == status);
    if (parsedStatus.isEmpty) {
      throw FormatException('Status pesanan tidak dikenal: $status');
    }

    return Order(
      id: id,
      items: items.map((e) => e.toDomain()).toList(),
      deliveryMethod: deliveryMethodFromApi(deliveryMethod),
      deliveryAddress: deliveryAddress ?? 'Ambil di UMKM',
      paymentMethod: paymentMethodFromApi(paymentMethod),
      paymentStatus: paymentStatus,
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      total: total,
      createdAt: createdAt,
      status: parsedStatus.first,
      review: review?.toDomain(),
      deliveryLatitude: deliveryLatitude,
      deliveryLongitude: deliveryLongitude,
    );
  }
}
