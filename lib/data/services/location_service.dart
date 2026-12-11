import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../model/nominatim_place_api_model.dart';

/// Service stateless tunggal untuk GPS (Geolocator) dan geocoding (Nominatim).
class LocationService {
  const LocationService({required this._httpClient});

  final http.Client _httpClient;

  static const String _nominatimBaseUrl = 'https://nominatim.openstreetmap.org';
  static const Duration _timeout = Duration(seconds: 10);
  static const Map<String, String> _headers = {
    'User-Agent': 'CookBox-App/1.0 (contact: support@cookbox.app)',
    'Accept': 'application/json',
  };

  /// Mencari tempat berdasarkan [query] menggunakan Nominatim API.
  Future<List<NominatimPlaceApiModel>> searchPlaces(String query) async {
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) return [];

    final uri = Uri.parse(
      '$_nominatimBaseUrl/search?q=${Uri.encodeQueryComponent(trimmedQuery)}&format=jsonv2&limit=5&countrycodes=id',
    );

    final decoded = await _getJson(uri, errorPrefix: 'Gagal mencari tempat');
    if (decoded is! List) return [];

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(NominatimPlaceApiModel.fromJson)
        .toList();
  }

  /// Mengambil nama alamat dari koordinat [lat] dan [lng] via reverse geocoding.
  Future<String> reverseGeocode(double lat, double lng) async {
    final uri = Uri.parse(
      '$_nominatimBaseUrl/reverse?lat=$lat&lon=$lng&format=jsonv2',
    );

    final decoded = await _getJson(uri, errorPrefix: 'Gagal memuat alamat');
    if (decoded is Map<String, dynamic> &&
        decoded.containsKey('display_name')) {
      return decoded['display_name'].toString();
    }

    return 'Lokasi: ${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';
  }

  Future<dynamic> _getJson(Uri uri, {required String errorPrefix}) async {
    final http.Response response;
    try {
      response = await _httpClient
          .get(uri, headers: _headers)
          .timeout(_timeout);
    } on TimeoutException {
      throw Exception('$errorPrefix. Koneksi ke layanan peta habis waktu.');
    } on SocketException {
      throw Exception('$errorPrefix. Periksa koneksi internet.');
    } on http.ClientException {
      throw Exception('$errorPrefix. Periksa koneksi internet.');
    }

    if (response.statusCode != 200) {
      throw Exception(
        '$errorPrefix. Server mengembalikan kode ${response.statusCode}.',
      );
    }

    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw Exception('$errorPrefix. Format respons layanan peta tidak valid.');
    }
  }

  /// Mengambil posisi GPS saat ini (instance method agar dapat di-mock).
  Future<Position> getCurrentPosition({
    LocationAccuracy accuracy = LocationAccuracy.medium,
  }) async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Layanan lokasi mati. Aktifkan lokasi lalu coba lagi.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw Exception('Izin lokasi ditolak, tidak bisa mengambil lokasi.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Izin lokasi ditolak permanen. Ubah izin di pengaturan perangkat.',
      );
    }

    return Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: accuracy,
        timeLimit: _timeout,
      ),
    );
  }

  /// Menghitung jarak lurus antara dua koordinat dalam satuan meter.
  double distanceInMeters(
    double fromLatitude,
    double fromLongitude,
    double toLatitude,
    double toLongitude,
  ) {
    return Geolocator.distanceBetween(
      fromLatitude,
      fromLongitude,
      toLatitude,
      toLongitude,
    );
  }
}
