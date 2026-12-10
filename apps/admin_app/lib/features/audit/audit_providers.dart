import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api/export.dart';
import 'audit_models.dart';
import 'audit_repository.dart';

/// Paginated notifier for `/v1/admin/audit` keyed by [AuditLogFilter].
class AuditFeedNotifier extends AsyncNotifier<AuditFeedState> {
  AuditFeedNotifier(this.filter);

  final AuditLogFilter filter;

  @override
  Future<AuditFeedState> build() => _loadFirstPage();

  Future<AuditFeedState> _loadFirstPage() async {
    final res = await ref
        .watch(auditRepositoryProvider)
        .fetchPage(filter: filter, page: 1);
    return AuditFeedState(
      items: res.items,
      page: res.page.toInt(),
      total: res.total.toInt(),
    );
  }

  Future<void> refresh() async {
    try {
      final fresh = await _loadFirstPage();
      if (!ref.mounted) return;
      state = AsyncData<AuditFeedState>(fresh);
    } on Object catch (error, stackTrace) {
      if (!ref.mounted) return;
      if (!state.hasValue) {
        state = AsyncError<AuditFeedState>(error, stackTrace);
      }
      rethrow;
    }
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData<AuditFeedState>(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );
    try {
      final nextPage = current.page + 1;
      final res = await ref
          .read(auditRepositoryProvider)
          .fetchPage(filter: filter, page: nextPage);
      if (!ref.mounted) return;
      final seen = <String>{for (final item in current.items) item.id};
      final merged = <AuditEntryDto>[
        ...current.items,
        for (final item in res.items)
          if (seen.add(item.id)) item,
      ];
      state = AsyncData<AuditFeedState>(
        AuditFeedState(
          items: merged,
          page: res.page.toInt(),
          total: res.total.toInt(),
        ),
      );
    } on Object catch (error) {
      if (!ref.mounted) return;
      state = AsyncData<AuditFeedState>(
        current.copyWith(isLoadingMore: false, loadMoreError: error),
      );
    }
  }
}

final auditFeedProvider = AsyncNotifierProvider.autoDispose
    .family<AuditFeedNotifier, AuditFeedState, AuditLogFilter>(
      AuditFeedNotifier.new,
    );
