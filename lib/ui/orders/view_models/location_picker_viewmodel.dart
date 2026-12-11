import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../../data/repositories/location_repository.dart';
import '../../../domain/models/delivery_location.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// ViewModel untuk layar pemilih lokasi peta (`LocationPickerScreen`).
/// Mengelola GPS awal, pencarian alamat dengan debounce, dan reverse geocoding.
class LocationPickerViewModel extends ChangeNotifier {
  LocationPickerViewModel({
    required this._locationRepository,
    this._initialLocation,
  }) {
    initLocationCommand = Command0<LatLng>(_initInitialPosition);
    moveToCurrentLocationCommand = Command0<LatLng>(_moveToCurrentLocation);
  }

  static const LatLng fallbackLocation = LatLng(-0.9150, 100.4600);

  final LocationRepository _locationRepository;
  final DeliveryLocation? _initialLocation;

  late final Command0<LatLng> initLocationCommand;
  late final Command0<LatLng> moveToCurrentLocationCommand;

  LatLng _currentCenter = fallbackLocation;
  String _currentAddress = 'Mencari alamat...';
  bool _isLoadingInitialLocation = true;
  bool _isFetchingAddress = false;
  bool _isSearching = false;
  bool _showSearchResults = false;
  List<DeliveryLocation> _searchResults = [];
  String? _gpsFallbackWarning;

  Timer? _searchDebounceTimer;
  Timer? _reverseGeocodeDebounceTimer;
  int _searchRequestId = 0;

  LatLng get currentCenter => _currentCenter;
  String get currentAddress => _currentAddress;
  bool get isLoadingInitialLocation => _isLoadingInitialLocation;
  bool get isFetchingAddress => _isFetchingAddress;
  bool get isSearching => _isSearching;
  bool get showSearchResults => _showSearchResults;
  List<DeliveryLocation> get searchResults => List.unmodifiable(_searchResults);
  String? get gpsFallbackWarning => _gpsFallbackWarning;

  DeliveryLocation buildSelectedLocation() {
    return DeliveryLocation(
      latitude: _currentCenter.latitude,
      longitude: _currentCenter.longitude,
      address: _currentAddress,
    );
  }

  Future<Result<LatLng>> _initInitialPosition() async {
    _gpsFallbackWarning = null;
    if (_initialLocation != null) {
      _currentCenter = LatLng(
        _initialLocation.latitude,
        _initialLocation.longitude,
      );
      _currentAddress = _initialLocation.address;
      _isLoadingInitialLocation = false;
      notifyListeners();
      return Result.ok(_currentCenter);
    }

    try {
      final position = await _locationRepository.getCurrentPosition();
      _currentCenter = LatLng(position.latitude, position.longitude);
      _isLoadingInitialLocation = false;
      notifyListeners();
      unawaited(_reverseGeocodeCenter(_currentCenter));
      return Result.ok(_currentCenter);
    } catch (e) {
      _currentCenter = fallbackLocation;
      _isLoadingInitialLocation = false;
      _gpsFallbackWarning =
          'Lokasi GPS tidak dapat diakses ($e). Menggunakan lokasi default.';
      notifyListeners();
      unawaited(_reverseGeocodeCenter(_currentCenter));
      return Result.ok(_currentCenter);
    }
  }

  Future<Result<LatLng>> _moveToCurrentLocation() async {
    try {
      final position = await _locationRepository.getCurrentPosition();
      final target = LatLng(position.latitude, position.longitude);
      _currentCenter = target;
      notifyListeners();
      triggerReverseGeocodeDebounced(target);
      return Result.ok(target);
    } catch (e) {
      return Result.error(Exception('Gagal mendapatkan lokasi GPS: $e'));
    }
  }

  void updateCenter(LatLng center, {required bool triggerReverseGeocode}) {
    _currentCenter = center;
    if (triggerReverseGeocode) {
      triggerReverseGeocodeDebounced(center);
    }
  }

  void onSearchChanged(String query) {
    _searchDebounceTimer?.cancel();
    final trimmed = query.trim();

    if (trimmed.isEmpty) {
      _showSearchResults = false;
      _searchResults = [];
      _isSearching = false;
      notifyListeners();
      return;
    }

    _showSearchResults = true;
    _isSearching = true;
    notifyListeners();

    final currentId = ++_searchRequestId;
    _searchDebounceTimer = Timer(const Duration(milliseconds: 700), () async {
      try {
        final results = await _locationRepository.searchPlaces(trimmed);
        if (currentId != _searchRequestId) return;
        _searchResults = results;
        _isSearching = false;
        notifyListeners();
      } catch (_) {
        if (currentId != _searchRequestId) return;
        _searchResults = [];
        _isSearching = false;
        notifyListeners();
      }
    });
  }

  LatLng selectSearchResult(DeliveryLocation location) {
    final target = LatLng(location.latitude, location.longitude);
    _currentCenter = target;
    _currentAddress = location.address;
    _isFetchingAddress = false;
    _showSearchResults = false;
    _searchResults = [];
    notifyListeners();
    return target;
  }

  void triggerReverseGeocodeDebounced(LatLng center) {
    _reverseGeocodeDebounceTimer?.cancel();
    _isFetchingAddress = true;
    _currentAddress = 'Mencari alamat...';
    notifyListeners();

    _reverseGeocodeDebounceTimer = Timer(
      const Duration(milliseconds: 700),
      () => _reverseGeocodeCenter(center),
    );
  }

  Future<void> _reverseGeocodeCenter(LatLng center) async {
    try {
      final address = await _locationRepository.reverseGeocode(
        center.latitude,
        center.longitude,
      );
      _currentAddress = address;
      _isFetchingAddress = false;
      notifyListeners();
    } catch (_) {
      _currentAddress =
          'Lokasi: ${center.latitude.toStringAsFixed(5)}, ${center.longitude.toStringAsFixed(5)}';
      _isFetchingAddress = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _reverseGeocodeDebounceTimer?.cancel();
    initLocationCommand.dispose();
    moveToCurrentLocationCommand.dispose();
    super.dispose();
  }
}
