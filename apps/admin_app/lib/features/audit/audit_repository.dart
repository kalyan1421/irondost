import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import 'audit_models.dart';

/// Repository for `/v1/admin/audit`.
class AuditRepository {
  const AuditRepository(this._api);

  final IronDostAdminApi _api;

  String? _nonEmpty(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<AuditPageDto> fetchPage({
    required AuditLogFilter filter,
    required int page,
    int pageSize = auditPageSize,
  }) {
    return _api.openapi.adminControllerAuditLog(
      entity: _nonEmpty(filter.entity),
      entityId: _nonEmpty(filter.entityId),
      actorId: _nonEmpty(filter.actorId),
      action: _nonEmpty(filter.action),
      from: _nonEmpty(filter.from),
      to: _nonEmpty(filter.to),
      page: page,
      pageSize: pageSize,
    );
  }
}

final Provider<AuditRepository> auditRepositoryProvider =
    Provider<AuditRepository>((ref) {
      return AuditRepository(ref.watch(adminApiProvider));
    });
