import '../../domain/models/promo_preference.dart';
import '../../domain/models/umkm.dart';
import '../../domain/models/umkm_promo.dart';

/// Repository Single Source of Truth untuk kabar promo UMKM dan status
/// baca/tutup notifikasi promo lokal (state per-instance, tanpa `static` global).
class PromoRepository {
  PromoRepository({List<UmkmPromo>? initialPromos})
    : _promos = List<UmkmPromo>.unmodifiable(initialPromos ?? _defaultPromos);

  static final List<UmkmPromo> _defaultPromos = [
    UmkmPromo(
      id: 'promo-1',
      umkmId: 'umkm-1',
      type: PromoPreference.discount,
      title: 'Diskon paket masak 25%',
      body: 'Dapur Bu Tini sedang memberi diskon paket masak 25%.',
      discountPercent: 25,
      createdAt: DateTime(2026, 11, 9, 8, 0),
    ),
    UmkmPromo(
      id: 'promo-2',
      umkmId: 'umkm-1',
      type: 'Produk Baru',
      title: 'Paket bumbu rendang kini tersedia',
      body: 'Dapur Bu Tini punya produk baru: paket bumbu rendang.',
      createdAt: DateTime(2026, 11, 8, 15, 0),
    ),
    UmkmPromo(
      id: 'promo-3',
      umkmId: 'umkm-2',
      type: PromoPreference.discount,
      title: 'Diskon sayur segar 15%',
      body: 'Pasar Segar Bu Sari sedang memberi diskon sayur segar 15%.',
      discountPercent: 15,
      createdAt: DateTime(2026, 11, 7, 10, 0),
    ),
    UmkmPromo(
      id: 'promo-4',
      umkmId: 'umkm-3',
      type: 'Paket Hemat',
      title: 'Paket lauk 3 hari lebih hemat',
      body: 'Kantin Mbak Sari menawarkan paket lauk 3 hari yang lebih hemat.',
      createdAt: DateTime(2026, 11, 9, 12, 0),
    ),
    UmkmPromo(
      id: 'promo-5',
      umkmId: 'umkm-4',
      type: 'Paket Hemat',
      title: 'Paket anak kos mingguan',
      body: 'Dapur Hemat Kampus menawarkan paket anak kos mingguan.',
      createdAt: DateTime(2026, 11, 6, 9, 0),
    ),
  ];

  final List<UmkmPromo> _promos;
  final List<String> _readIds = [];
  final Set<String> _dismissedIds = {};

  bool isRead(String promoId) => _readIds.contains(promoId);

  /// Menandai promo sudah dibuka. Aman dipanggil berulang kali.
  void markAsRead(String promoId) {
    if (!_readIds.contains(promoId)) _readIds.add(promoId);
  }

  /// Menutup promo dari daftar notifikasi.
  void dismiss(String promoId) {
    _dismissedIds.add(promoId);
  }

  /// Mengembalikan status dibuka dan ditutup ke awal pada instance ini.
  void resetNotificationState() {
    _readIds.clear();
    _dismissedIds.clear();
  }

  /// Daftar notifikasi promo yang ditampilkan:
  /// 1) promo yang ditutup dibuang,
  /// 2) yang belum dibuka di atas, urut dari yang terbaru,
  /// 3) yang sudah dibuka di bawah, urut sesuai waktu dibuka.
  List<PromoMatch> inboxFrom(List<PromoMatch> matches) {
    final visible = matches
        .where((match) => !_dismissedIds.contains(match.promo.id))
        .toList();

    final unread = visible.where((match) => !isRead(match.promo.id)).toList()
      ..sort((a, b) => b.promo.createdAt.compareTo(a.promo.createdAt));

    final read = visible.where((match) => isRead(match.promo.id)).toList()
      ..sort(
        (a, b) => _readIds
            .indexOf(a.promo.id)
            .compareTo(_readIds.indexOf(b.promo.id)),
      );

    return [...unread, ...read];
  }

  /// Jumlah notifikasi promo yang belum dibuka dan belum ditutup.
  int unreadCount(List<PromoMatch> matches) {
    return matches
        .where(
          (match) =>
              !_dismissedIds.contains(match.promo.id) &&
              !isRead(match.promo.id),
        )
        .length;
  }

  /// Mengambil daftar promo terbaru.
  Future<List<UmkmPromo>> fetchPromos() async {
    return _promos;
  }

  /// Memetakan promo yang cocok dengan UMKM yang diikuti beserta preferensinya.
  List<PromoMatch> findMatching(List<Umkm> umkmList, List<UmkmPromo> promos) {
    final matches = <PromoMatch>[];
    for (final umkm in umkmList) {
      final preference = umkm.promo;
      if (preference == null) continue;
      for (final promo in promos) {
        if (promo.umkmId == umkm.id && _isWanted(promo, preference)) {
          matches.add(PromoMatch(umkm: umkm, promo: promo));
        }
      }
    }
    return matches;
  }

  bool _isWanted(UmkmPromo promo, PromoPreference preference) {
    if (!preference.types.contains(promo.type)) return false;

    if (promo.type == PromoPreference.discount) {
      final minDiscount = preference.minDiscount;
      final percent = promo.discountPercent;
      if (minDiscount != null && (percent == null || percent < minDiscount)) {
        return false;
      }
    }
    return true;
  }
}
