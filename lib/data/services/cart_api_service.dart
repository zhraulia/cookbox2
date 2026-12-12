import '../model/cart_api_model.dart';
import 'api_client.dart';

/// Service HTTP untuk endpoint keranjang pengguna (`/cart`).
class CartApiService {
  const CartApiService({required this._apiClient});

  final ApiClient _apiClient;

  /// Memuat seluruh item dari `GET /cart`.
  Future<List<CartItemApiModel>> fetchCart() async {
    final data = await _apiClient.get('/cart');
    if (data is! List<dynamic>) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Format keranjang dari server tidak valid.',
      );
    }

    try {
      return data.map((raw) {
        if (raw is! Map<String, dynamic>) {
          throw const FormatException('Item keranjang bukan objek JSON.');
        }
        return CartItemApiModel.fromJson(raw);
      }).toList();
    } on FormatException {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Data keranjang dari server tidak dapat dibaca.',
      );
    }
  }

  /// Menambahkan satu atau beberapa porsi lewat `POST /cart/items`.
  Future<CartItemApiModel> addItem({
    required String menuId,
    required int quantity,
  }) async {
    final data = await _apiClient.post(
      '/cart/items',
      body: {'menuId': menuId, 'quantity': quantity},
    );
    return _parseCartItemResponse(data);
  }

  /// Menetapkan jumlah item lewat `PUT /cart/items/{menuId}`.
  Future<CartItemApiModel> updateQuantity({
    required String menuId,
    required int quantity,
  }) async {
    final data = await _apiClient.put(
      '/cart/items/${Uri.encodeComponent(menuId)}',
      body: {'quantity': quantity},
    );
    return _parseCartItemResponse(data);
  }

  /// Menghapus satu item lewat `DELETE /cart/items/{menuId}`.
  Future<void> deleteItem(String menuId) async {
    await _apiClient.delete(
      '/cart/items/${Uri.encodeComponent(menuId)}',
    );
  }

  /// Mengosongkan keranjang server lewat `DELETE /cart`.
  Future<void> clearCart() async {
    await _apiClient.delete('/cart');
  }

  CartItemApiModel _parseCartItemResponse(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Format item keranjang dari server tidak valid.',
      );
    }

    try {
      return CartItemApiModel.fromJson(data);
    } on FormatException {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Data item keranjang dari server tidak dapat dibaca.',
      );
    }
  }
}
