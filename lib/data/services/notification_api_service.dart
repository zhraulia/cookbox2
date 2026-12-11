import '../model/notification_api_model.dart';
import 'api_client.dart';

/// Service stateless untuk komunikasi HTTP endpoint riwayat notifikasi (`/notifications`).
class NotificationApiService {
  const NotificationApiService({required this._apiClient});

  final ApiClient _apiClient;

  /// Mengambil daftar notifikasi dari `GET /notifications`.
  Future<NotificationFeedApiModel> fetchNotifications({
    bool unreadOnly = false,
    String? type,
    int? after,
  }) async {
    final params = <String, String>{};
    if (unreadOnly) params['unread'] = 'true';
    if (type != null && type.trim().isNotEmpty) params['type'] = type.trim();
    if (after != null && after >= 0) params['after'] = after.toString();

    final query = params.isEmpty
        ? ''
        : '?${Uri(queryParameters: params).query}';
    final data = await _apiClient.get('/notifications$query');

    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Format respons notifikasi dari server tidak valid.',
      );
    }

    try {
      return NotificationFeedApiModel.fromJson(data);
    } catch (_) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Data notifikasi dari server tidak dapat dibaca.',
      );
    }
  }

  /// Menandai satu notifikasi sudah dibaca lewat `PATCH /notifications/{id}/read`.
  Future<AppNotificationApiModel> markAsRead(String id) async {
    final data = await _apiClient.patch(
      '/notifications/${Uri.encodeComponent(id)}/read',
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Format respons notifikasi dari server tidak valid.',
      );
    }

    try {
      return AppNotificationApiModel.fromJson(data);
    } catch (_) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Data notifikasi dari server tidak dapat dibaca.',
      );
    }
  }

  /// Menandai seluruh notifikasi pengguna sudah dibaca lewat `POST /notifications/read-all`.
  Future<void> markAllAsRead() async {
    await _apiClient.post('/notifications/read-all');
  }

  /// Menghapus satu notifikasi secara permanen lewat `DELETE /notifications/{id}`.
  Future<void> deleteNotification(String id) async {
    await _apiClient.delete('/notifications/${Uri.encodeComponent(id)}');
  }
}
