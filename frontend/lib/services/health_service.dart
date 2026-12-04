import '../core/network/api_client.dart';
import '../models/health_status.dart';

class HealthService {
  HealthService(this._client);

  final ApiClient _client;

  Future<HealthStatus> check() async {
    final envelope = await _client.get('/api/health');
    final data = envelope.data;
    final online = data is Map && data['status'] == 'ok';
    final healthImageUpload = data is Map ? data['imageUpload'] : null;
    final fallbackEnabled =
        healthImageUpload is Map && healthImageUpload['enabled'] == true;

    if (!online) {
      return const HealthStatus(online: false);
    }

    try {
      final capEnvelope = await _client.get('/api/capabilities');
      final capData = capEnvelope.data;
      final capImage = capData is Map ? capData['imageUpload'] : null;
      if (capImage is Map) {
        return HealthStatus(
          online: true,
          imageUploadEnabled: capImage['enabled'] == true,
          imageUploadAvailable: capImage['available'] == true,
          authRequired: capImage['authRequired'] == true,
          authenticated: capImage['authenticated'] == true,
        );
      }
    } catch (_) {
      // Fall back to /api/health when an older backend or test mock does not
      // implement /api/capabilities.
    }

    return HealthStatus(
      online: true,
      imageUploadEnabled: fallbackEnabled,
      imageUploadAvailable: fallbackEnabled,
    );
  }
}
