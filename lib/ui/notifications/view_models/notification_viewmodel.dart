import 'package:flutter/foundation.dart';

import '../../../data/repositories/notification_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../domain/models/app_notification.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// ViewModel untuk mengelola lencana lonceng dan riwayat notifikasi.
/// Disediakan lewat `MultiProvider` (bukan singleton global).
class NotificationViewModel extends ChangeNotifier {
  NotificationViewModel({required this._repository}) {
    loadCommand = Command1<NotificationFeed, bool>(_loadNotifications);
    markAllReadCommand = Command0<void>(_markAllAsRead);
    deleteCommand = Command1<void, String>(_deleteNotification);
  }

  final NotificationRepository _repository;

  late final Command1<NotificationFeed, bool> loadCommand;
  late final Command0<void> markAllReadCommand;
  late final Command1<void, String> deleteCommand;

  int _unreadCount = 0;
  List<AppNotification> _items = [];
  String? _errorMessage;

  int get unreadCount => _unreadCount;
  List<AppNotification> get items => List.unmodifiable(_items);
  bool get isLoading => loadCommand.running;
  String? get errorMessage => _errorMessage;

  /// Memuat daftar notifikasi dan jumlah belum dibaca dari server.
  Future<void> loadNotifications({bool unreadOnly = false}) async {
    await loadCommand.execute(unreadOnly);
  }

  Future<Result<NotificationFeed>> _loadNotifications(bool unreadOnly) async {
    _errorMessage = null;
    notifyListeners();
    try {
      final feed = await _repository.fetchNotifications(unreadOnly: unreadOnly);
      _unreadCount = feed.unreadCount;
      _items = feed.items;
      return Result.ok(feed);
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return Result.error(e);
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return Result.error(Exception(_errorMessage));
    } finally {
      notifyListeners();
    }
  }

  /// Memperbarui angka `unreadCount` secara senyap (saat buka Beranda / FCM foreground).
  Future<void> refreshUnreadCount() async {
    try {
      final feed = await _repository.fetchNotifications();
      _unreadCount = feed.unreadCount;
      _items = feed.items;
      notifyListeners();
    } catch (e) {
      debugPrint('[Notifikasi] Gagal memperbarui jumlah belum dibaca: $e');
    }
  }

  /// Menandai satu notifikasi sudah dibaca secara optimistik lalu sinkron ke server.
  Future<void> markAsRead(String id) async {
    final index = _items.indexWhere((item) => item.id == id);
    final wasUnread = index != -1 ? !_items[index].isRead : false;

    if (wasUnread) {
      _items[index] = _items[index].copyWith(isRead: true);
      if (_unreadCount > 0) _unreadCount--;
      notifyListeners();
    }

    try {
      final updated = await _repository.markAsRead(id);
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
    await markAllReadCommand.execute();
    return markAllReadCommand.completed;
  }

  Future<Result<void>> _markAllAsRead() async {
    try {
      await _repository.markAllAsRead();
      _items = _items.map((item) => item.copyWith(isRead: true)).toList();
      _unreadCount = 0;
      notifyListeners();
      return const Result.ok(null);
    } on Exception catch (e) {
      debugPrint('[Notifikasi] Gagal menandai semua dibaca: $e');
      return Result.error(e);
    }
  }

  /// Menghapus satu notifikasi dari server dan daftar lokal.
  Future<bool> deleteNotification(String id) async {
    await deleteCommand.execute(id);
    return deleteCommand.completed;
  }

  Future<Result<void>> _deleteNotification(String id) async {
    try {
      await _repository.deleteNotification(id);
      final index = _items.indexWhere((item) => item.id == id);
      if (index != -1) {
        final removed = _items.removeAt(index);
        if (!removed.isRead && _unreadCount > 0) {
          _unreadCount--;
        }
        notifyListeners();
      }
      return const Result.ok(null);
    } on Exception catch (e) {
      debugPrint('[Notifikasi] Gagal menghapus notifikasi ($id): $e');
      return Result.error(e);
    }
  }

  /// Mengosongkan state notifikasi di memori (misalnya saat logout).
  void clear() {
    _unreadCount = 0;
    _items = [];
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    loadCommand.dispose();
    markAllReadCommand.dispose();
    deleteCommand.dispose();
    super.dispose();
  }
}
