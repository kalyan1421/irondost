import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';

/// Repository for `/v1/admin/campaigns`, strictly using the generated OpenAPI client.
class CampaignsRepository {
  const CampaignsRepository(this._api);

  final IronDostAdminApi _api;

  Future<List<CampaignDto>> fetchHistory() {
    return _api.openapi.adminCampaignsControllerList();
  }

  Future<AudienceCountDto> countAudience(CampaignAudienceDto body) {
    return _api.openapi.adminCampaignsControllerAudienceCount(body: body);
  }

  Future<TestResultDto> sendTest(TestCampaignDto body) {
    return _api.openapi.adminCampaignsControllerTest(body: body);
  }

  Future<CampaignDto> createCampaign(CreateCampaignDto body) {
    return _api.openapi.adminCampaignsControllerCreate(body: body);
  }

  Future<CampaignDto> cancelCampaign(String id) {
    return _api.openapi.adminCampaignsControllerCancel(id: id);
  }
}

final campaignsRepositoryProvider = Provider<CampaignsRepository>((ref) {
  return CampaignsRepository(ref.watch(adminApiProvider));
});
