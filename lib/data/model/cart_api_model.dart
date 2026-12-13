import '../../domain/models/cart_item.dart';
import '../../domain/models/item.dart';
import '../../utils/json_helpers.dart';

/// DTO satu item pada respons endpoint keranjang.
class CartItemApiModel {
  const CartItemApiModel({
    required this.menuId,
    required this.umkmId,
    required this.title,
    required this.merchantName,
    required this.price,
    required this.quantity,
    this.stock,
    this.subtitle,
    this.imageUrl,
  });

  final String menuId;
  final String umkmId;
  final String title;
  final String? subtitle;
  final String merchantName;
  final String? imageUrl;
  final int price;
  final int quantity;
  final int? stock;

  factory CartItemApiModel.fromJson(Map<String, dynamic> json) {
    final rawSubtitle = json['subtitle'];
    final rawImageUrl = json['imageUrl'];
    if (rawSubtitle != null && rawSubtitle is! String) {
      throw const FormatException(
        'Field subtitle harus berupa teks atau null.',
      );
    }
    if (rawImageUrl != null && rawImageUrl is! String) {
      throw const FormatException(
        'Field imageUrl harus berupa teks atau null.',
      );
    }

    return CartItemApiModel(
      menuId: JsonHelpers.requireString(json, 'menuId'),
      umkmId: JsonHelpers.requireString(json, 'umkmId'),
      title: JsonHelpers.requireString(json, 'title'),
      subtitle: rawSubtitle as String?,
      merchantName: JsonHelpers.requireString(json, 'merchantName'),
      imageUrl: rawImageUrl as String?,
      price: JsonHelpers.requireInt(json, 'price'),
      quantity: JsonHelpers.requireInt(json, 'quantity'),
      stock: (json['stock'] as num?)?.toInt(),
    );
  }

  CartItemApiModel copyWith({int? quantity, int? stock}) {
    return CartItemApiModel(
      menuId: menuId,
      umkmId: umkmId,
      title: title,
      subtitle: subtitle,
      merchantName: merchantName,
      imageUrl: imageUrl,
      price: price,
      quantity: quantity ?? this.quantity,
      stock: stock ?? this.stock,
    );
  }

  /// Mengubah DTO API menjadi item domain untuk dipakai layar keranjang.
  CartItem toDomain() {
    return CartItem(
      item: Item(
        id: menuId,
        title: title,
        subtitle: subtitle ?? '',
        description: '',
        merchantName: merchantName,
        category: '',
        imageUrl: imageUrl,
        price: price,
        stock: stock,
      ),
      quantity: quantity,
    );
  }
}
