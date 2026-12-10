import 'dart:convert';

import '../../data/api/export.dart';

/// Page size matching web `apps/admin/src/app/(app)/audit/page.tsx`.
const int auditPageSize = 30;

/// Immutable filter set for `GET /v1/admin/audit`.
class AuditLogFilter {
  const AuditLogFilter({
    this.entity = '',
    this.entityId = '',
    this.actorId = '',
    this.action = '',
    this.from = '',
    this.to = '',
  });

  final String entity;
  final String entityId;
  final String actorId;
  final String action;
  final String from;
  final String to;

  int get activeCount {
    var count = 0;
    if (entity.trim().isNotEmpty) count++;
    if (entityId.trim().isNotEmpty) count++;
    if (actorId.trim().isNotEmpty) count++;
    if (action.trim().isNotEmpty) count++;
    if (from.trim().isNotEmpty) count++;
    if (to.trim().isNotEmpty) count++;
    return count;
  }

  bool get hasActiveFilters => activeCount > 0;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is AuditLogFilter &&
            other.entity == entity &&
            other.entityId == entityId &&
            other.actorId == actorId &&
            other.action == action &&
            other.from == from &&
            other.to == to);
  }

  @override
  int get hashCode => Object.hash(entity, entityId, actorId, action, from, to);
}

/// Paginated state for the audit log list.
class AuditFeedState {
  const AuditFeedState({
    required this.items,
    required this.page,
    required this.total,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<AuditEntryDto> items;
  final int page;
  final int total;
  final bool isLoadingMore;
  final Object? loadMoreError;

  bool get hasMore => items.length < total;

  AuditFeedState copyWith({
    List<AuditEntryDto>? items,
    int? page,
    int? total,
    bool? isLoadingMore,
    Object? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return AuditFeedState(
      items: items ?? this.items,
      page: page ?? this.page,
      total: total ?? this.total,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError: clearLoadMoreError
          ? null
          : (loadMoreError ?? this.loadMoreError),
    );
  }
}

/// Humanizes an audit action identifier (`"order.status_changed"` -> `"Order status changed"`),
/// matching web `audit/page.tsx`.
String describeAuditAction(String action) {
  final trimmed = action.trim();
  if (trimmed.isEmpty) return action;
  final text = trimmed.replaceAll(RegExp(r'[._]+'), ' ');
  return text[0].toUpperCase() + text.substring(1);
}

/// Humanizes an audit entity identifier (`"business_settings"` -> `"Business settings"`).
String describeAuditEntity(String entity) {
  final trimmed = entity.trim();
  if (trimmed.isEmpty) return entity;
  final text = trimmed.replaceAll('_', ' ');
  return text[0].toUpperCase() + text.substring(1);
}

/// Formats an audit entry's `data` payload as 2-space indented JSON, or returns `null` when absent.
String? formatAuditPayload(Object? data) {
  if (data == null) return null;
  try {
    return const JsonEncoder.withIndent('  ').convert(data);
  } on Object {
    return data.toString();
  }
}
