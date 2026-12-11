import '../../domain/models/app_notification.dart';
import '../../utils/json_helpers.dart';

/// DTO satu notifikasi dari API `/notifications`.
class AppNotificationApiModel {
  const AppNotificationApiModel({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.relatedId,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final String type;
  final String title;
  final String body;
  final String? relatedId;
  final bool isRead;
  final DateTime createdAt;

  factory AppNotificationApiModel.fromJson(Map<String, dynamic> json) {
    return AppNotificationApiModel(
      id: JsonHelpers.requireString(json, 'id'),
      type: json['type']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      relatedId: json['relatedId']?.toString(),
      isRead: json['isRead'] == true,
      createdAt: JsonHelpers.requireDateTime(json, 'createdAt'),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'title': title,
    'body': body,
    'relatedId': relatedId,
    'isRead': isRead,
    'createdAt': createdAt.toIso8601String(),
  };

  AppNotification toDomain() {
    return AppNotification(
      id: id,
      type: type,
      title: title,
      body: body,
      relatedId: relatedId,
      isRead: isRead,
      createdAt: createdAt,
    );
  }
}

/// DTO respons lengkap `GET /notifications`.
class NotificationFeedApiModel {
  const NotificationFeedApiModel({
    required this.unreadCount,
    required this.items,
  });

  final int unreadCount;
  final List<AppNotificationApiModel> items;

  factory NotificationFeedApiModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    if (rawItems is! List<dynamic>) {
      throw const FormatException('Field items notifikasi harus berupa List.');
    }

    final unreadCount = JsonHelpers.requireInt(json, 'unreadCount');
    final items = rawItems.map((raw) {
      if (raw is! Map<String, dynamic>) {
        throw const FormatException('Item notifikasi harus berupa objek JSON.');
      }
      return AppNotificationApiModel.fromJson(raw);
    }).toList();

    return NotificationFeedApiModel(unreadCount: unreadCount, items: items);
  }

  Map<String, dynamic> toJson() => {
    'unreadCount': unreadCount,
    'items': items.map((e) => e.toJson()).toList(),
  };

  NotificationFeed toDomain() {
    return NotificationFeed(
      unreadCount: unreadCount,
      items: items.map((e) => e.toDomain()).toList(),
    );
  }
}
