import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import 'dues_models.dart';

class DuesRepository {
  const DuesRepository({required this.api});

  final IronDostAdminApi api;

  Future<DuesSummaryDto> fetchSummary() {
    return api.openapi.adminDuesControllerSummary();
  }

  Future<AdminDuesPageDto> fetchPage({
    required DuesFilter filter,
    required int page,
    int pageSize = duesPageSize,
  }) {
    final trimmedCustomer = filter.customer.trim();
    return api.openapi.adminDuesControllerList(
      minDaysOverdue: filter.minDaysOverdue,
      customer: trimmedCustomer.isEmpty ? null : trimmedCustomer,
      includeWaived: filter.includeWaived ? true : null,
      page: page,
      pageSize: pageSize,
    );
  }
}

final duesRepositoryProvider = Provider<DuesRepository>((ref) {
  return DuesRepository(api: ref.watch(adminApiProvider));
});
