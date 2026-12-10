import '../models/app_notification.dart';
import 'api_client.dart';

/// Service HTTP untuk mengambil dan mengelola riwayat notifikasi lewat API.
class NotificationService {
  NotificationService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// Mengambil daftar notifikasi dari `GET /notifications`.
  Future<NotificationFeed> fetchNotifications({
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
      return NotificationFeed.fromJson(data);
    } catch (_) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Data notifikasi dari server tidak dapat dibaca.',
      );
    }
  }

  /// Menandai satu notifikasi sudah dibaca lewat `PATCH /notifications/{id}/read`.
  Future<AppNotification> markAsRead(String id) async {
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
      return AppNotification.fromJson(data);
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
