import 'dart:typed_data';

/// Payload foto ulasan dalam memori (berbasis byte agar jalan di HP & Chrome).
class ReviewPhotoUpload {
  const ReviewPhotoUpload({required this.bytes, required this.fileName});

  final Uint8List bytes;
  final String fileName;
}

/// Model domain ulasan untuk pesanan yang telah selesai.
class Review {
  const Review({
    required this.id,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.photoUrl,
  });

  final String id;
  final int rating;
  final String comment;
  final DateTime createdAt;
  final String? photoUrl;

  /// Membuat salinan objek dengan field yang diperbarui.
  Review copyWith({
    String? id,
    int? rating,
    String? comment,
    DateTime? createdAt,
    String? photoUrl,
    bool clearPhotoUrl = false,
  }) {
    return Review(
      id: id ?? this.id,
      rating: rating ?? this.rating,
      comment: comment ?? this.comment,
      createdAt: createdAt ?? this.createdAt,
      photoUrl: clearPhotoUrl ? null : (photoUrl ?? this.photoUrl),
    );
  }
}
