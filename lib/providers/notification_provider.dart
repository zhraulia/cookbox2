import 'package:flutter/foundation.dart';

import '../data/api_client.dart';
import '../data/notification_service.dart';
import '../models/app_notification.dart';

/// Provider singleton untuk mengelola lencana lonceng dan riwayat notifikasi.
class NotificationProvider extends ChangeNotifier {
  NotificationProvider._internal();

  static final NotificationProvider _instance =
      NotificationProvider._internal();

  /// Mengembalikan instance singleton yang sama.
  factory NotificationProvider() => _instance;

  /// Akses static singleton untuk dipakai di UI dan handler FCM.
  static NotificationProvider get instance => _instance;

  NotificationService _service = NotificationService();

  /// Mengganti [NotificationService] untuk keperluan unit/widget test.
  @visibleForTesting
  set notificationService(NotificationService service) => _service = service;

  int _unreadCount = 0;
  List<AppNotification> _items = [];
  bool _isLoading = false;
  String? _errorMessage;

  int get unreadCount => _unreadCount;
  List<AppNotification> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Memuat daftar notifikasi dan jumlah belum dibaca dari server.
  Future<void> loadNotifications({bool unreadOnly = false}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final feed = await _service.fetchNotifications(unreadOnly: unreadOnly);
      _unreadCount = feed.unreadCount;
      _items = feed.items;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Memperbarui angka `unreadCount` secara senyap (misalnya saat buka Beranda
  /// atau saat push FCM masuk di foreground).
  Future<void> refreshUnreadCount() async {
    try {
      final feed = await _service.fetchNotifications();
      _unreadCount = feed.unreadCount;
      _items = feed.items;
      notifyListeners();
    } catch (e) {
      debugPrint('[Notifikasi] Gagal memperbarui jumlah belum dibaca: $e');
    }
  }

  /// Menandai satu notifikasi sudah dibaca dan memperbarui `unreadCount`.
  Future<void> markAsRead(String id) async {
    final index = _items.indexWhere((item) => item.id == id);
    final wasUnread = index != -1 ? !_items[index].isRead : false;

    if (wasUnread) {
      _items[index] = _items[index].copyWith(isRead: true);
      if (_unreadCount > 0) _unreadCount--;
      notifyListeners();
    }

    try {
      final updated = await _service.markAsRead(id);
      final idx = _items.indexWhere((item) => item.id == id);
      if (idx != -1) {
        _items[idx] = updated;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[Notifikasi] Gagal menandai dibaca ($id): $e');
    }
  }

  /// Menandai semua notifikasi sudah dibaca.
  Future<bool> markAllAsRead() async {
    try {
      await _service.markAllAsRead();
      _items = _items.map((item) => item.copyWith(isRead: true)).toList();
      _unreadCount = 0;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('[Notifikasi] Gagal menandai semua dibaca: $e');
      return false;
    }
  }

  /// Menghapus satu notifikasi dari server dan daftar lokal.
  Future<bool> deleteNotification(String id) async {
    try {
      await _service.deleteNotification(id);
      final index = _items.indexWhere((item) => item.id == id);
      if (index != -1) {
        final removed = _items.removeAt(index);
        if (!removed.isRead && _unreadCount > 0) {
          _unreadCount--;
        }
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint('[Notifikasi] Gagal menghapus notifikasi ($id): $e');
      return false;
    }
  }

  /// Mengosongkan state notifikasi di memori (misalnya saat logout).
  void clear() {
    _unreadCount = 0;
    _items = [];
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }
}
