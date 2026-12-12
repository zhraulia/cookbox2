import '../../domain/models/review.dart';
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

  /// Membuat ulasan baru lewat `POST /orders/{kode}/review` (JSON atau multipart).
  Future<ReviewApiModel> createReview(
    String kode, {
    required int rating,
    required String comment,
    ReviewPhotoUpload? photo,
  }) async {
    final path = '/orders/${Uri.encodeComponent(kode)}/review';
    final dynamic data;
    if (photo != null) {
      data = await _apiClient.sendMultipart(
        'POST',
        path,
        fields: {'rating': rating.toString(), 'comment': comment},
        fileFieldName: 'photo',
        fileBytes: photo.bytes,
        fileName: photo.fileName,
      );
    } else {
      data = await _apiClient.post(
        path,
        body: {'rating': rating, 'comment': comment},
      );
    }
    return _parseReviewResponse(data);
  }

  /// Mengubah ulasan yang sudah ada lewat `PUT /orders/{kode}/review`.
  Future<ReviewApiModel> updateReview(
    String kode, {
    required int rating,
    required String comment,
    ReviewPhotoUpload? photo,
    bool removePhoto = false,
  }) async {
    final path = '/orders/${Uri.encodeComponent(kode)}/review';
    final dynamic data;
    if (photo != null) {
      data = await _apiClient.sendMultipart(
        'PUT',
        path,
        fields: {'rating': rating.toString(), 'comment': comment},
        fileFieldName: 'photo',
        fileBytes: photo.bytes,
        fileName: photo.fileName,
      );
    } else {
      data = await _apiClient.put(
        path,
        body: {
          'rating': rating,
          'comment': comment,
          if (removePhoto) 'removePhoto': true,
        },
      );
    }
    return _parseReviewResponse(data);
  }

  /// Menghapus ulasan secara permanen lewat `DELETE /orders/{kode}/review`.
  Future<void> deleteReview(String kode) async {
    await _apiClient.delete('/orders/${Uri.encodeComponent(kode)}/review');
  }

  ReviewApiModel _parseReviewResponse(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Format respons ulasan dari server tidak valid.',
      );
    }

    try {
      return ReviewApiModel.fromJson(data);
    } catch (_) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Data ulasan dari server tidak dapat dibaca.',
      );
    }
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
