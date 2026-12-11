import 'package:geolocator/geolocator.dart';

import '../../domain/models/delivery_location.dart';
import '../services/location_service.dart';

/// Repository Single Source of Truth untuk layanan lokasi (GPS & geocoding).
/// Memetakan DTO [NominatimPlaceApiModel] dari [LocationService] menjadi
/// domain model [DeliveryLocation].
class LocationRepository {
  const LocationRepository({required this._locationService});

  final LocationService _locationService;

  /// Mencari daftar lokasi berdasarkan [query].
  Future<List<DeliveryLocation>> searchPlaces(String query) async {
    final dtos = await _locationService.searchPlaces(query);
    return dtos.map((dto) => dto.toDomain()).toList();
  }

  /// Mengubah koordinat menjadi alamat teks.
  Future<String> reverseGeocode(double latitude, double longitude) {
    return _locationService.reverseGeocode(latitude, longitude);
  }

  /// Mengambil posisi GPS perangkat saat ini.
  Future<Position> getCurrentPosition({
    LocationAccuracy accuracy = LocationAccuracy.medium,
  }) {
    return _locationService.getCurrentPosition(accuracy: accuracy);
  }

  /// Menghitung jarak lurus antara dua titik koordinat dalam meter.
  double distanceInMeters(
    double fromLatitude,
    double fromLongitude,
    double toLatitude,
    double toLongitude,
  ) {
    return _locationService.distanceInMeters(
      fromLatitude,
      fromLongitude,
      toLatitude,
      toLongitude,
    );
  }
}
