import '../../domain/models/app_notification.dart';
import '../services/notification_api_service.dart';

/// Repository Single Source of Truth untuk riwayat notifikasi pengguna.
/// Mengubah DTO dari [NotificationApiService] menjadi Domain Model.
class NotificationRepository {
  const NotificationRepository({required this._apiService});

  final NotificationApiService _apiService;

  /// Mengambil feed notifikasi dari server.
  Future<NotificationFeed> fetchNotifications({
    bool unreadOnly = false,
    String? type,
    int? after,
  }) async {
    final dto = await _apiService.fetchNotifications(
      unreadOnly: unreadOnly,
      type: type,
      after: after,
    );
    return dto.toDomain();
  }

  /// Menandai satu notifikasi sudah dibaca di server.
  Future<AppNotification> markAsRead(String id) async {
    final dto = await _apiService.markAsRead(id);
    return dto.toDomain();
  }

  /// Menandai semua notifikasi sudah dibaca di server.
  Future<void> markAllAsRead() => _apiService.markAllAsRead();

  /// Menghapus satu notifikasi secara permanen di server.
  Future<void> deleteNotification(String id) =>
      _apiService.deleteNotification(id);
}
