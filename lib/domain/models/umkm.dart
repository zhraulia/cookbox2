import 'promo_preference.dart';

/// Model domain satu UMKM mitra.
class Umkm {
  const Umkm({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.rating,
    this.address,
    this.phoneNumber,
    this.imageUrl,
    this.latitude,
    this.longitude,
    this.promo,
  });

  final String id;
  final String name;
  final String description;
  final String category;
  final double rating;
  final String? address;
  final String? phoneNumber;
  final String? imageUrl;
  final double? latitude;
  final double? longitude;

  /// Pilihan promo pengguna. null berarti pengguna belum mengikuti UMKM ini.
  final PromoPreference? promo;

  /// Status ikuti diturunkan dari promo, bukan disimpan terpisah.
  bool get isFollowing => promo != null;

  /// Membuat salinan UMKM dengan pilihan promo baru (atau null untuk
  /// berhenti mengikuti).
  Umkm withPromo(PromoPreference? newPromo) {
    return Umkm(
      id: id,
      name: name,
      description: description,
      category: category,
      rating: rating,
      address: address,
      phoneNumber: phoneNumber,
      imageUrl: imageUrl,
      latitude: latitude,
      longitude: longitude,
      promo: newPromo,
    );
  }
}
