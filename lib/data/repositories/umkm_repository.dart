import '../../domain/models/promo_preference.dart';
import '../../domain/models/umkm.dart';

/// Repository Single Source of Truth untuk daftar UMKM dan status ikuti/promo.
/// Seluruh state disimpan per-instance (bukan `static` global) dan disuntikkan
/// melalui `MultiProvider` agar terisolasi serta mudah diuji.
class UmkmRepository {
  UmkmRepository({List<Umkm>? initialUmkmList})
    : _umkmList = List<Umkm>.from(initialUmkmList ?? _seedUmkmList);

  static const List<Umkm> _seedUmkmList = [
    Umkm(
      id: 'umkm-1',
      name: 'Dapur Bu Tini',
      description: 'Paket masak rumahan dengan bumbu yang sudah ditakar.',
      category: 'Paket Masak',
      rating: 4.9,
      address: 'Jl. Limau Manis No. 12, Padang',
      phoneNumber: '+6281200000001',
      latitude: -0.9150,
      longitude: 100.4590,
    ),
    Umkm(
      id: 'umkm-2',
      name: 'Pasar Segar Bu Sari',
      description: 'Sayur dan bahan segar dipilih setiap hari.',
      category: 'Segar',
      rating: 4.8,
      address: 'Jl. Pasar Raya No. 5, Padang',
      phoneNumber: '+6281200000002',
      latitude: -0.9500,
      longitude: 100.3600,
    ),
    Umkm(
      id: 'umkm-3',
      name: 'Kantin Mbak Sari',
      description: 'Lauk instan praktis untuk makan sehari-hari.',
      category: 'Lauk Instan',
      rating: 4.9,
      address: 'Jl. Kampus Unand, Padang',
      phoneNumber: '+6281200000003',
      latitude: -0.9145,
      longitude: 100.4610,
    ),
    Umkm(
      id: 'umkm-4',
      name: 'Dapur Hemat Kampus',
      description: 'Menu hemat untuk anak kos dengan bahan sudah ditakar.',
      category: 'Hemat Kos',
      rating: 4.7,
      address: 'Jl. Limau Manis Selatan, Padang',
      phoneNumber: '+6281200000004',
      latitude: -0.9250,
      longitude: 100.4560,
    ),
    Umkm(
      id: 'umkm-5',
      name: 'Dapur Barokah Kampus',
      description: 'Spesialis paket bumbu siap olah dan olahan Nusantara.',
      category: 'Paket Masak',
      rating: 4.9,
      address: 'Jl. Dr. Hamka, Padang',
      phoneNumber: '+6281200000005',
      latitude: -0.9005,
      longitude: 100.3490,
    ),
  ];

  final List<Umkm> _umkmList;

  /// Mengambil daftar UMKM.
  Future<List<Umkm>> fetchUmkm({bool simulateError = false}) async {
    await Future<void>.delayed(const Duration(seconds: 1));
    if (simulateError) {
      throw Exception('Gagal memuat data UMKM. Periksa koneksi internet.');
    }
    return List.unmodifiable(_umkmList);
  }

  /// Create atau Update: menyimpan pilihan promo untuk UMKM tertentu.
  Umkm setPromo(String umkmId, PromoPreference promo) {
    return _update(umkmId, (umkm) => umkm.withPromo(promo));
  }

  /// Delete: berhenti mengikuti UMKM (pilihan promo dihapus).
  Umkm clearPromo(String umkmId) {
    return _update(umkmId, (umkm) => umkm.withPromo(null));
  }

  /// Mencari UMKM berdasarkan nama toko, null jika tidak ditemukan.
  Umkm? findByName(String name) {
    final target = name.toLowerCase();
    for (final umkm in _umkmList) {
      if (umkm.name.toLowerCase() == target) return umkm;
    }
    return null;
  }

  /// Mencari UMKM berdasarkan id, null jika tidak ditemukan.
  Umkm? findById(String id) {
    final normalizedId = id.startsWith('umkm-') ? id : 'umkm-$id';
    for (final umkm in _umkmList) {
      if (umkm.id == id || umkm.id == normalizedId) return umkm;
    }
    return null;
  }

  Umkm _update(String umkmId, Umkm Function(Umkm) change) {
    final index = _umkmList.indexWhere((umkm) => umkm.id == umkmId);
    if (index == -1) {
      throw ArgumentError.value(umkmId, 'umkmId', 'UMKM tidak ditemukan.');
    }

    final updated = change(_umkmList[index]);
    _umkmList[index] = updated;
    return updated;
  }
}
