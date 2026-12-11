import 'umkm.dart';

/// Model domain satu promo yang diumumkan oleh sebuah UMKM.
class UmkmPromo {
  const UmkmPromo({
    required this.id,
    required this.umkmId,
    required this.type,
    required this.title,
    this.body = '',
    this.discountPercent,
    required this.createdAt,
  });

  final String id;
  final String umkmId;

  /// Salah satu dari [PromoPreference.availableTypes].
  final String type;
  final String title;

  /// Deskripsi singkat promo (sesuai kesepakatan Kontrak API Revisi 2).
  final String body;

  /// Persentase diskon, hanya terisi untuk jenis Diskon.
  final int? discountPercent;

  /// Waktu promo diumumkan, dipakai untuk mengurutkan dari yang terbaru.
  final DateTime createdAt;
}

/// Pasangan UMKM dan promonya yang cocok dengan pilihan pengguna.
class PromoMatch {
  const PromoMatch({required this.umkm, required this.promo});

  final Umkm umkm;
  final UmkmPromo promo;
}
