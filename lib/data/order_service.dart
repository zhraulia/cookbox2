import '../models/cart_item.dart';
import '../models/order.dart';
import '../utils/order_labels.dart';
import 'api_client.dart';

/// Service HTTP untuk mengambil, membuat, dan membayar pesanan lewat API.
class OrderService {
  OrderService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// Mengambil daftar pesanan milik pengguna login dari `GET /orders`.
  Future<List<Order>> fetchOrders() async {
    final data = await _apiClient.get('/orders');
    if (data is! List<dynamic>) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Format daftar pesanan dari server tidak valid.',
      );
    }

    try {
      return data.map((raw) {
        if (raw is! Map<String, dynamic>) {
          throw const FormatException('Item pesanan bukan objek JSON.');
        }
        return Order.fromJson(raw);
      }).toList();
    } catch (_) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Data pesanan dari server tidak dapat dibaca.',
      );
    }
  }

  /// Mengambil detail satu pesanan berdasarkan [kode] dari `GET /orders/{kode}`.
  Future<Order> fetchOrder(String kode) async {
    final data = await _apiClient.get('/orders/${Uri.encodeComponent(kode)}');
    return _parseOrderResponse(data);
  }

  /// Membuat pesanan baru lewat `POST /orders`.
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

    final body = <String, dynamic>{
      'deliveryMethod': deliveryMethod,
      'paymentMethod': paymentMethod,
      'items': items
          .map((e) => {'menuId': e.item.id, 'quantity': e.quantity})
          .toList(),
    };

    // Untuk ambil_sendiri, alamat dan koordinat tidak dikirim ke server.
    if (deliveryMethod == 'diantar') {
      body['deliveryAddress'] = address;
      body['deliveryLatitude'] = latitude;
      body['deliveryLongitude'] = longitude;
    }

    final data = await _apiClient.post('/orders', body: body);
    return _parseOrderResponse(data);
  }

  /// Mengonfirmasi pembayaran pesanan (QRIS / Virtual Account) lewat `POST /orders/{kode}/pay`.
  Future<Order> payOrder(String kode) async {
    final data = await _apiClient.post(
      '/orders/${Uri.encodeComponent(kode)}/pay',
    );
    return _parseOrderResponse(data);
  }

  Order _parseOrderResponse(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Format respons pesanan dari server tidak valid.',
      );
    }

    try {
      return Order.fromJson(data);
    } catch (_) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Data pesanan dari server tidak dapat dibaca.',
      );
    }
  }
}
