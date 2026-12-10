/// Model satu item riwayat notifikasi dari `GET /notifications`.
class AppNotification {
  const AppNotification({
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

  /// Mengubah JSON dari server menjadi objek [AppNotification].
  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? '';
    if (id.isEmpty) {
      throw const FormatException('Field id notifikasi tidak boleh kosong.');
    }

    return AppNotification(
      id: id,
      type: json['type']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      relatedId: json['relatedId']?.toString(),
      isRead: json['isRead'] == true,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  /// Membuat salinan notifikasi dengan status [isRead] yang diperbarui.
  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      type: type,
      title: title,
      body: body,
      relatedId: relatedId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }
}

/// Respons lengkap `GET /notifications` yang berisi jumlah belum dibaca dan daftar item.
class NotificationFeed {
  const NotificationFeed({
    required this.unreadCount,
    required this.items,
  });

  final int unreadCount;
  final List<AppNotification> items;

  factory NotificationFeed.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    if (rawItems is! List<dynamic>) {
      throw const FormatException('Field items notifikasi harus berupa List.');
    }

    final unreadCount = (json['unreadCount'] as num).toInt();
    final items = rawItems.map((raw) {
      if (raw is! Map<String, dynamic>) {
        throw const FormatException('Item notifikasi harus berupa objek JSON.');
      }
      return AppNotification.fromJson(raw);
    }).toList();

    return NotificationFeed(unreadCount: unreadCount, items: items);
  }
}
