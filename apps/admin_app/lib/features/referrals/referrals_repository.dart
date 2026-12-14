import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';

const int referralsPageSize = 25;

/// Repository for `/v1/admin/referrals`.
///
/// Uses the generated client for `GET /v1/admin/referrals`. For `POST /v1/admin/referrals/{id}/void`,
/// sends `{"reason": ...}` via [Dio] because the checked-in generated method has no request-body
/// parameter yet while the admin brief requires every void reason asked for in the UI to reach the API.
class ReferralsRepository {
  const ReferralsRepository(this._api, this._dio);

  final IronDostAdminApi _api;
  final Dio _dio;

  Future<AdminReferralPageDto> fetchReferrals({
    ReferralStatus? status,
    int page = 1,
    int pageSize = referralsPageSize,
  }) {
    return _api.openapi.adminReferralsControllerList(
      status: status,
      page: page,
      pageSize: pageSize,
    );
  }

  Future<AdminReferralDto> voidReferral({
    required String id,
    required String reason,
  }) async {
    final trimmed = reason.trim();
    final response = await _dio.post<Object?>(
      '/v1/admin/referrals/${Uri.encodeComponent(id)}/void',
      data: <String, Object?>{'reason': trimmed},
    );
    final raw = response.data;
    if (raw is! Map<Object?, Object?>) {
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
      );
    }
    final json = <String, Object?>{
      for (final entry in raw.entries)
        if (entry.key is String) entry.key as String: entry.value,
    };
    return AdminReferralDto.fromJson(json);
  }
}

final referralsRepositoryProvider = Provider<ReferralsRepository>((ref) {
  return ReferralsRepository(
    ref.watch(adminApiProvider),
    ref.watch(dioProvider),
  );
});
