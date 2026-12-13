import 'api_client.dart';

/// Service untuk mengikuti atau berhenti mengikuti UMKM lewat CookBox API.
class FollowApiService {
  const FollowApiService({required ApiClient apiClient})
    : _apiClient = apiClient;

  final ApiClient _apiClient;

  /// Mengikuti UMKM dan mengaktifkan seluruh jenis notifikasi promo.
  Future<void> followUmkm({
    required String umkmId,
    required List<String> types,
    int? minDiscount,
  }) async {
    final numericId = _numericUmkmId(umkmId);
    await _apiClient.put(
      '/follows/$numericId',
      body: {'types': List<String>.from(types), 'minDiscount': minDiscount},
    );
  }

  /// Berhenti mengikuti UMKM secara idempoten.
  Future<void> unfollowUmkm(String umkmId) async {
    await _apiClient.delete('/follows/${_numericUmkmId(umkmId)}');
  }

  int _numericUmkmId(String umkmId) {
    final raw = umkmId.trim().replaceFirst(
      RegExp(r'^umkm-', caseSensitive: false),
      '',
    );
    final parsed = int.tryParse(raw);
    if (parsed == null || parsed < 1) {
      throw const ApiException(
        statusCode: 422,
        code: 'VALIDATION_ERROR',
        message: 'ID UMKM tidak valid.',
      );
    }
    return parsed;
  }
}
