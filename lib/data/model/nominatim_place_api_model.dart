import '../../domain/models/delivery_location.dart';

/// DTO hasil pencarian tempat dari OpenStreetMap Nominatim API.
class NominatimPlaceApiModel {
  const NominatimPlaceApiModel({
    required this.latitude,
    required this.longitude,
    required this.displayName,
  });

  final double latitude;
  final double longitude;
  final String displayName;

  factory NominatimPlaceApiModel.fromJson(Map<String, dynamic> json) {
    return NominatimPlaceApiModel(
      latitude: double.tryParse(json['lat']?.toString() ?? '') ?? 0.0,
      longitude: double.tryParse(json['lon']?.toString() ?? '') ?? 0.0,
      displayName: json['display_name']?.toString() ?? 'Lokasi tidak dikenal',
    );
  }

  Map<String, dynamic> toJson() => {
    'lat': latitude.toString(),
    'lon': longitude.toString(),
    'display_name': displayName,
  };

  DeliveryLocation toDomain() {
    return DeliveryLocation(
      latitude: latitude,
      longitude: longitude,
      address: displayName,
    );
  }
}
