import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nama_project/data/notification_service.dart';
import 'package:nama_project/models/app_notification.dart';
import 'package:nama_project/providers/notification_provider.dart';
import 'package:nama_project/widgets/notification_bell_button.dart';

/// NotificationService palsu agar pengujian berjalan tanpa jaringan.
class FakeNotificationService extends NotificationService {
  List<AppNotification> store = [
    AppNotification(
      id: '15',
      type: 'order_confirmed',
      title: 'Pesanan dikonfirmasi',
      body: 'Pesanan CKB-90214 berhasil dibuat.',
      relatedId: 'CKB-90214',
      isRead: false,
      createdAt: DateTime.parse('2026-12-10T10:00:00+07:00'),
    ),
    AppNotification(
      id: '14',
      type: 'promo',
      title: 'Promo spesial',
      body: 'Diskon 25% hari ini.',
      relatedId: null,
      isRead: true,
      createdAt: DateTime.parse('2026-12-10T09:00:00+07:00'),
    ),
  ];

  @override
  Future<NotificationFeed> fetchNotifications({
    bool unreadOnly = false,
    String? type,
    int? after,
  }) async {
    final unreadCount = store.where((n) => !n.isRead).length;
    final items = unreadOnly
        ? store.where((n) => !n.isRead).toList()
        : List<AppNotification>.from(store);
    return NotificationFeed(unreadCount: unreadCount, items: items);
  }

  @override
  Future<AppNotification> markAsRead(String id) async {
    final index = store.indexWhere((n) => n.id == id);
    store[index] = store[index].copyWith(isRead: true);
    return store[index];
  }

  @override
  Future<void> markAllAsRead() async {
    store = store.map((n) => n.copyWith(isRead: true)).toList();
  }

  @override
  Future<void> deleteNotification(String id) async {
    store.removeWhere((n) => n.id == id);
  }
}

void main() {
  test('AppNotification.fromJson dan NotificationFeed.fromJson memetakan JSON',
      () {
    final feed = NotificationFeed.fromJson({
      'unreadCount': 1,
      'items': [
        {
          'id': '15',
          'type': 'order_confirmed',
          'title': 'Pesanan dikonfirmasi',
          'body': 'Pesanan CKB-90214 berhasil dibuat.',
          'relatedId': 'CKB-90214',
          'isRead': false,
          'createdAt': '2026-12-10T10:00:00+07:00',
        },
        {
          'id': '14',
          'type': 'promo',
          'title': 'Promo',
          'body': 'Diskon 20%.',
          'relatedId': null,
          'isRead': true,
          'createdAt': '2026-12-10T09:00:00+07:00',
        },
      ],
    });

    expect(feed.unreadCount, 1);
    expect(feed.items.length, 2);
    expect(feed.items.first.id, '15');
    expect(feed.items.first.relatedId, 'CKB-90214');
    expect(feed.items.first.isRead, isFalse);
    expect(feed.items.last.relatedId, isNull);
    expect(feed.items.last.isRead, isTrue);
  });

  test('NotificationProvider memuat, menandai dibaca, dan menghapus notifikasi',
      () async {
    final provider = NotificationProvider.instance
      ..clear()
      ..notificationService = FakeNotificationService();

    await provider.loadNotifications();
    expect(provider.unreadCount, 1);
    expect(provider.items.length, 2);

    await provider.markAsRead('15');
    expect(provider.unreadCount, 0);
    expect(provider.items.first.isRead, isTrue);

    await provider.deleteNotification('15');
    expect(provider.items.length, 1);
  });

  testWidgets('NotificationBellButton menampilkan lencana unreadCount',
      (tester) async {
    final provider = NotificationProvider.instance
      ..clear()
      ..notificationService = FakeNotificationService();
    await provider.loadNotifications();

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: NotificationBellButton()),
        ),
      ),
    );

    expect(find.text('1'), findsOneWidget);

    await provider.markAllAsRead();
    await tester.pump();

    expect(find.text('1'), findsNothing);
  });
}
