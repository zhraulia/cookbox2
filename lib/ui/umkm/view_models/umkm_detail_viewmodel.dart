import 'package:flutter/foundation.dart';

import '../../../data/repositories/item_repository.dart';
import '../../../data/repositories/location_repository.dart';
import '../../../domain/models/item.dart';
import '../../../domain/models/umkm.dart';
import '../../../utils/command.dart';
import '../../../utils/distance_formatter.dart';
import '../../../utils/error_message.dart';
import '../../../utils/result.dart';

/// ViewModel untuk layar Detail UMKM (`UmkmDetailScreen`).
class UmkmDetailViewModel extends ChangeNotifier {
  UmkmDetailViewModel({
    required this.umkm,
    required this._itemRepository,
    required this._locationRepository,
  }) {
    loadMenusCommand = Command0<List<Item>>(_loadMenus);
    loadDistanceCommand = Command0<String?>(_loadDistance);
  }

  final Umkm umkm;
  final ItemRepository _itemRepository;
  final LocationRepository _locationRepository;

  late final Command0<List<Item>> loadMenusCommand;
  late final Command0<String?> loadDistanceCommand;

  List<Item> _menus = [];
  String _errorMessage = '';
  String? _distanceLabel;
  bool _hasLoadedMenus = false;

  bool get isLoadingMenus =>
      loadMenusCommand.running || (!_hasLoadedMenus && _errorMessage.isEmpty);
  bool get hasMenuError =>
      _errorMessage.isNotEmpty && !loadMenusCommand.running;
  String get errorMessage => _errorMessage;
  List<Item> get menus => List.unmodifiable(_menus);
  String? get distanceLabel => _distanceLabel;

  Future<Result<List<Item>>> _loadMenus() async {
    _errorMessage = '';
    notifyListeners();
    try {
      _menus = await _itemRepository.fetchItemsByMerchant(umkm.name);
      _hasLoadedMenus = true;
      return Result.ok(_menus);
    } catch (e) {
      _errorMessage = errorMessageOf(e);
      _hasLoadedMenus = true;
      return Result.error(Exception(_errorMessage));
    } finally {
      notifyListeners();
    }
  }

  Future<Result<String?>> _loadDistance() async {
    final lat = umkm.latitude;
    final lng = umkm.longitude;
    if (lat == null || lng == null) return const Result.ok(null);

    try {
      final position = await _locationRepository.getCurrentPosition();
      final meters = _locationRepository.distanceInMeters(
        position.latitude,
        position.longitude,
        lat,
        lng,
      );
      _distanceLabel = '${formatDistance(meters)} dari lokasimu';
      notifyListeners();
      return Result.ok(_distanceLabel);
    } catch (e) {
      debugPrint('Gagal memuat jarak UMKM: $e');
      return const Result.ok(null);
    }
  }

  @override
  void dispose() {
    loadMenusCommand.dispose();
    loadDistanceCommand.dispose();
    super.dispose();
  }
}
