import '../model/auth_api_model.dart';
import 'api_client.dart';

/// Service stateless untuk endpoint pendaftaran perangkat FCM (`/devices`).
class DeviceApiService {
  const DeviceApiService({required this._apiClient});

  final ApiClient _apiClient;

  /// Mendaftarkan FID perangkat ke `POST /devices`.
  Future<void> registerDevice({
    required String deviceId,
    required String platform,
  }) async {
    final request = RegisterDeviceRequestApiModel(
      deviceId: deviceId,
      platform: platform,
    );
    await _apiClient.post('/devices', body: request.toJson());
  }

  /// Menghapus FID perangkat lewat `DELETE /devices/{deviceId}`.
  Future<void> unregisterDevice(String deviceId) async {
    await _apiClient
        .delete('/devices/${Uri.encodeComponent(deviceId)}')
        .timeout(const Duration(seconds: 3));
  }
}
