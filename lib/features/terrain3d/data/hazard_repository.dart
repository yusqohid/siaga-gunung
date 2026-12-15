import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../domain/hazard_models.dart';

class HazardRepository {
  final ApiClient client;

  HazardRepository({ApiClient? client}) : client = client ?? ApiClient();

  Future<HazardZoneCollection> getZones(String volcanoId) async {
    final response = await client.dio.get(
      '${ApiConstants.volcanoesEndpoint}/$volcanoId${ApiConstants.hazardZonesSuffix}',
    );
    return HazardZoneCollection.fromJson(response.data as Map<String, dynamic>);
  }
}
