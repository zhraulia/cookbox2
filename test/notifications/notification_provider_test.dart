import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:nama_project/data/model/notification_api_model.dart';
import 'package:nama_project/data/repositories/notification_repository.dart';
import 'package:nama_project/ui/core/widgets/notification_bell_button.dart';
import 'package:nama_project/ui/notifications/view_models/notification_viewmodel.dart';

import '../../testing/fakes/fake_services.dart';

void main() {
  test(
    'NotificationFeedApiModel.fromJson memetakan JSON ke domain model dengan benar',
    () {
      final dto = NotificationFeedApiModel.fromJson({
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
      final feed = dto.toDomain();

      expect(feed.unreadCount, 1);
      expect(feed.items.length, 2);
      expect(feed.items.first.id, '15');
      expect(feed.items.first.relatedId, 'CKB-90214');
      expect(feed.items.first.isRead, isFalse);
      expect(feed.items.last.relatedId, isNull);
      expect(feed.items.last.isRead, isTrue);
    },
  );

  test(
    'NotificationViewModel memuat, menandai dibaca, dan menghapus notifikasi',
    () async {
      final repository = NotificationRepository(
        apiService: FakeNotificationApiService(),
      );
      final viewModel = NotificationViewModel(repository: repository);

      await viewModel.loadNotifications();
      expect(viewModel.unreadCount, 1);
      expect(viewModel.items.length, 2);

      await viewModel.markAsRead('15');
      expect(viewModel.unreadCount, 0);
      expect(viewModel.items.first.isRead, isTrue);

      await viewModel.deleteNotification('15');
      expect(viewModel.items.length, 1);
    },
  );

  testWidgets('NotificationBellButton menampilkan lencana unreadCount', (
    tester,
  ) async {
    final repository = NotificationRepository(
      apiService: FakeNotificationApiService(),
    );
    final viewModel = NotificationViewModel(repository: repository);
    await viewModel.loadNotifications();

    await tester.pumpWidget(
      ChangeNotifierProvider<NotificationViewModel>.value(
        value: viewModel,
        child: const MaterialApp(
          home: Scaffold(body: Center(child: NotificationBellButton())),
        ),
      ),
    );

    expect(find.text('1'), findsOneWidget);

    await viewModel.markAllAsRead();
    await tester.pump();

    expect(find.text('1'), findsNothing);
  });
}
