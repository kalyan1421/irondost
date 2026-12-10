import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import 'insights_models.dart';

/// Repository for `/v1/admin/insights` and `/v1/admin/insights/lapsed`, using only the generated client.
class InsightsRepository {
  const InsightsRepository(this._api);

  final IronDostAdminApi _api;

  Future<InsightsDto> fetchInsights(InsightsDateRange range) {
    return _api.openapi.insightsControllerInsights(
      from: range.from,
      to: range.to,
    );
  }

  Future<LapsedCustomerPageDto> fetchLapsed({
    required Days days,
    int page = 1,
    int pageSize = lapsedCustomersPageSize,
  }) {
    return _api.openapi.insightsControllerLapsed(
      days: days,
      page: page,
      pageSize: pageSize,
    );
  }
}

final insightsRepositoryProvider = Provider<InsightsRepository>((ref) {
  return InsightsRepository(ref.watch(adminApiProvider));
});
