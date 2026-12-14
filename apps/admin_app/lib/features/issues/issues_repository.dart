import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import 'issues_models.dart';

class IssuesRepository {
  const IssuesRepository({required this.api});

  final IronDostAdminApi api;

  Future<IssuePageDto> fetchPage({
    required IssuesFilter filter,
    required int page,
    int pageSize = issuesPageSize,
  }) {
    final trimmedSearch = filter.search.trim();
    return api.openapi.adminIssuesControllerList(
      status: filter.status,
      handledById: filter.handledById,
      search: trimmedSearch.isEmpty ? null : trimmedSearch,
      overdue: filter.overdue ? true : null,
      page: page,
      pageSize: pageSize,
    );
  }

  Future<IssueDto> fetchIssue(String id) {
    return api.openapi.adminIssuesControllerGet(id: id);
  }

  Future<IssueDto> sendReply({
    required String id,
    required String body,
  }) {
    return api.openapi.adminIssuesControllerMessage(
      id: id,
      body: IssueMessageBodyDto(body: body.trim()),
    );
  }

  Future<IssueDto> updateIssue({
    required String id,
    required UpdateIssueDto body,
  }) {
    return api.openapi.adminIssuesControllerUpdate(id: id, body: body);
  }

  Future<OrderDto> fetchOrderForIssue(String orderId) {
    return api.openapi.adminOrdersControllerGet(id: orderId);
  }
}

final issuesRepositoryProvider = Provider<IssuesRepository>((ref) {
  return IssuesRepository(api: ref.watch(adminApiProvider));
});
