import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../../data/repositories/location_repository.dart';
import '../../../data/repositories/promo_repository.dart';
import '../../../data/repositories/umkm_repository.dart';
import '../../../data/services/follow_api_service.dart';
import '../../../domain/models/promo_preference.dart';
import '../../../domain/models/umkm.dart';
import '../../../domain/models/umkm_promo.dart';
import '../../../utils/command.dart';
import '../../../utils/distance_formatter.dart';
import '../../../utils/error_message.dart';
import '../../../utils/result.dart';

/// Hasil penyimpanan preferensi promo untuk umpan balik UI.
class SavePromoOutcome {
  const SavePromoOutcome({
    required this.umkm,
    required this.wasFollowing,
    this.firstMatchingPromo,
  });

  final Umkm umkm;
  final bool wasFollowing;
  final UmkmPromo? firstMatchingPromo;
}

/// ViewModel untuk layar Daftar UMKM (`UmkmListScreen`).
/// Menggabungkan data dari [UmkmRepository], [PromoRepository], dan
/// [LocationRepository] sehingga tiap Repository tetap terisolasi.
class UmkmListViewModel extends ChangeNotifier {
  UmkmListViewModel({
    required UmkmRepository umkmRepository,
    required PromoRepository promoRepository,
    required LocationRepository locationRepository,
    FollowApiService? followApiService,
    this.simulateError = false,
  }) : _umkmRepository = umkmRepository,
       _promoRepository = promoRepository,
       _locationRepository = locationRepository,
       _followApiService = followApiService {
    loadUmkmCommand = Command0<List<Umkm>>(_loadUmkm);
    loadLocationCommand = Command0<Position?>(_loadUserLocation);
  }

  static const String followedFilter = 'Diikuti';
  static const List<String> categories = [
    'Semua',
    followedFilter,
    'Paket Masak',
    'Segar',
    'Lauk Instan',
    'Hemat Kos',
  ];

  final UmkmRepository _umkmRepository;
  final PromoRepository _promoRepository;
  final LocationRepository _locationRepository;
  final FollowApiService? _followApiService;
  final bool simulateError;

  late final Command0<List<Umkm>> loadUmkmCommand;
  late final Command0<Position?> loadLocationCommand;

  List<Umkm> _umkmList = [];
  Position? _userPosition;
  int _matchingPromosCount = 0;
  String _searchQuery = '';
  String _selectedCategory = 'Semua';
  String _errorMessage = '';
  bool _hasLoadedOnce = false;

  bool get isLoading =>
      loadUmkmCommand.running || (!_hasLoadedOnce && _errorMessage.isEmpty);
  bool get hasError => _errorMessage.isNotEmpty && !loadUmkmCommand.running;
  String get errorMessage => _errorMessage;
  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;
  int get matchingPromosCount => _matchingPromosCount;
  List<Umkm> get umkmList => List.unmodifiable(_umkmList);

  List<Umkm> get filteredUmkm {
    final query = _searchQuery.trim().toLowerCase();
    return _umkmList.where((umkm) {
      final matchesQuery =
          query.isEmpty ||
          '${umkm.name} ${umkm.description} ${umkm.category}'
              .toLowerCase()
              .contains(query);
      return matchesQuery && _matchesFilter(umkm);
    }).toList();
  }

  bool _matchesFilter(Umkm umkm) {
    if (_selectedCategory == 'Semua') return true;
    if (_selectedCategory == followedFilter) return umkm.isFollowing;
    return umkm.category == _selectedCategory;
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCategory(String category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    notifyListeners();
  }

  /// Label jarak UMKM dari posisi pengguna, atau `null` bila belum tersedia.
  String? distanceLabelFor(Umkm umkm) {
    if (_userPosition == null ||
        umkm.latitude == null ||
        umkm.longitude == null) {
      return null;
    }
    final meters = _locationRepository.distanceInMeters(
      _userPosition!.latitude,
      _userPosition!.longitude,
      umkm.latitude!,
      umkm.longitude!,
    );
    return formatDistance(meters);
  }

  Future<Result<List<Umkm>>> _loadUmkm() async {
    _errorMessage = '';
    notifyListeners();
    try {
      final data = await _umkmRepository.fetchUmkm(
        simulateError: simulateError,
      );
      _umkmList = data;
      _hasLoadedOnce = true;
      await refreshNotificationCount();
      return Result.ok(data);
    } catch (e) {
      _errorMessage = errorMessageOf(e);
      _hasLoadedOnce = true;
      return Result.error(Exception(_errorMessage));
    } finally {
      notifyListeners();
    }
  }

  Future<Result<Position?>> _loadUserLocation() async {
    try {
      _userPosition = await _locationRepository.getCurrentPosition();
      notifyListeners();
      return Result.ok(_userPosition);
    } catch (e) {
      debugPrint('Gagal memuat lokasi pengguna: $e');
      return const Result.ok(null);
    }
  }

  Future<void> refreshNotificationCount() async {
    try {
      final promos = await _promoRepository.fetchPromos();
      final matches = _promoRepository.findMatching(_umkmList, promos);
      _matchingPromosCount = _promoRepository.unreadCount(matches);
      notifyListeners();
    } catch (e) {
      debugPrint('Gagal memperbarui jumlah notifikasi promo: $e');
    }
  }

  Future<SavePromoOutcome> savePromoPreference(
    Umkm umkm,
    PromoPreference preference,
  ) async {
    final wasFollowing = umkm.isFollowing;
    await _followApiService?.followUmkm(
      umkmId: umkm.id,
      types: preference.types,
      minDiscount: preference.minDiscount,
    );
    final updated = _umkmRepository.setPromo(umkm.id, preference);
    _replaceInList(updated);

    UmkmPromo? firstMatch;
    try {
      final promos = await _promoRepository.fetchPromos();
      final matching = _promoRepository.findMatching([updated], promos);
      if (_promoRepository.unreadCount(matching) > 0) {
        firstMatch = matching.first.promo;
      }
    } catch (e) {
      debugPrint('Gagal memeriksa promo yang cocok: $e');
    }

    await refreshNotificationCount();
    return SavePromoOutcome(
      umkm: updated,
      wasFollowing: wasFollowing,
      firstMatchingPromo: firstMatch,
    );
  }

  Future<Umkm> unfollowUmkm(String umkmId) async {
    await _followApiService?.unfollowUmkm(umkmId);
    final updated = _umkmRepository.clearPromo(umkmId);
    _replaceInList(updated);
    await refreshNotificationCount();
    return updated;
  }

  void _replaceInList(Umkm updated) {
    _umkmList = _umkmList
        .map((umkm) => umkm.id == updated.id ? updated : umkm)
        .toList();
    notifyListeners();
  }

  @override
  void dispose() {
    loadUmkmCommand.dispose();
    loadLocationCommand.dispose();
    super.dispose();
  }
}
