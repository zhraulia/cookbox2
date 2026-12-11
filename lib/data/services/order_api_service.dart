import '../model/order_api_model.dart';
import 'api_client.dart';

/// Service stateless untuk komunikasi HTTP endpoint pesanan (`/orders`).
class OrderApiService {
  const OrderApiService({required this._apiClient});

  final ApiClient _apiClient;

  /// Mengambil daftar pesanan dari `GET /orders`.
  Future<List<OrderApiModel>> fetchOrders() async {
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
        return OrderApiModel.fromJson(raw);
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
  Future<OrderApiModel> fetchOrder(String kode) async {
    final data = await _apiClient.get('/orders/${Uri.encodeComponent(kode)}');
    return _parseOrderResponse(data);
  }

  /// Membuat pesanan baru lewat `POST /orders`.
  Future<OrderApiModel> createOrder({
    required Map<String, dynamic> payload,
  }) async {
    final data = await _apiClient.post('/orders', body: payload);
    return _parseOrderResponse(data);
  }

  /// Mengonfirmasi pembayaran pesanan lewat `POST /orders/{kode}/pay`.
  Future<OrderApiModel> payOrder(String kode) async {
    final data = await _apiClient.post(
      '/orders/${Uri.encodeComponent(kode)}/pay',
    );
    return _parseOrderResponse(data);
  }

  OrderApiModel _parseOrderResponse(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Format respons pesanan dari server tidak valid.',
      );
    }

    try {
      return OrderApiModel.fromJson(data);
    } catch (_) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Data pesanan dari server tidak dapat dibaca.',
      );
    }
  }
}
