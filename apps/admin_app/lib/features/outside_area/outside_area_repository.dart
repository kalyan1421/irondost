import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';

const int outsideAreaPageSize = 25;

/// Repository for `/v1/admin/area-interest` and `/v1/admin/area-interest/{id}/told`, using only the generated client.
class OutsideAreaRepository {
  const OutsideAreaRepository(this._api);

  final IronDostAdminApi _api;

  Future<AreaInterestOverviewDto> fetchOverview({
    required AreaInterestStatus status,
    int page = 1,
    int pageSize = outsideAreaPageSize,
  }) {
    return _api.openapi.adminAreaInterestControllerOverview(
      status: status,
      page: page,
      pageSize: pageSize,
    );
  }

  Future<AreaInterestItemDto> markTold(String id) {
    return _api.openapi.adminAreaInterestControllerTold(id: id);
  }
}

final outsideAreaRepositoryProvider = Provider<OutsideAreaRepository>((ref) {
  return OutsideAreaRepository(ref.watch(adminApiProvider));
});
