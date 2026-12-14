import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import 'dues_models.dart';
import 'dues_repository.dart';

/// Debounce window for typing into the Dues customer search box.
final duesSearchDebounceProvider = Provider<Duration>(
  (_) => const Duration(milliseconds: 300),
);

final duesSummaryProvider = FutureProvider.autoDispose<DuesSummaryDto>((ref) {
  return ref.watch(duesRepositoryProvider).fetchSummary();
});

@immutable
class DuesListState {
  const DuesListState({
    required this.items,
    required this.total,
    required this.totalDuePaise,
    required this.currentPage,
    required this.pageSize,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<AdminDueDto> items;
  final int total;
  final int totalDuePaise;
  final int currentPage;
  final int pageSize;
  final bool isLoadingMore;
  final ApiFailure? loadMoreError;

  bool get hasMore => items.length < total;

  DuesListState copyWith({
    List<AdminDueDto>? items,
    int? total,
    int? totalDuePaise,
    int? currentPage,
    int? pageSize,
    bool? isLoadingMore,
    ApiFailure? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return DuesListState(
      items: items ?? this.items,
      total: total ?? this.total,
      totalDuePaise: totalDuePaise ?? this.totalDuePaise,
      currentPage: currentPage ?? this.currentPage,
      pageSize: pageSize ?? this.pageSize,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError: clearLoadMoreError
          ? null
          : (loadMoreError ?? this.loadMoreError),
    );
  }
}

final duesListProvider = AsyncNotifierProvider.autoDispose
    .family<DuesListNotifier, DuesListState, DuesFilter>(
      DuesListNotifier.new,
    );

class DuesListNotifier extends AsyncNotifier<DuesListState> {
  DuesListNotifier(this.filter);

  final DuesFilter filter;

  @override
  Future<DuesListState> build() async {
    final repo = ref.watch(duesRepositoryProvider);
    final firstPage = await repo.fetchPage(filter: filter, page: 1);
    return DuesListState(
      items: List<AdminDueDto>.unmodifiable(firstPage.items),
      total: firstPage.total.toInt(),
      totalDuePaise: firstPage.totalDuePaise.toInt(),
      currentPage: 1,
      pageSize: firstPage.pageSize.toInt(),
    );
  }

  Future<void> loadNextPage() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData<DuesListState>(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );

    final nextPageNum = current.currentPage + 1;
    try {
      final pageData = await ref.read(duesRepositoryProvider).fetchPage(
        filter: filter,
        page: nextPageNum,
        pageSize: current.pageSize > 0 ? current.pageSize : duesPageSize,
      );
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      final seenIds = <String>{for (final item in latest.items) item.orderId};
      final merged = <AdminDueDto>[
        ...latest.items,
        for (final item in pageData.items)
          if (seenIds.add(item.orderId)) item,
      ];
      final resolvedTotal = pageData.total.toInt();
      final effectiveTotal = pageData.items.isEmpty
          ? merged.length
          : (resolvedTotal < merged.length ? merged.length : resolvedTotal);
      state = AsyncData<DuesListState>(
        latest.copyWith(
          items: List<AdminDueDto>.unmodifiable(merged),
          total: effectiveTotal,
          totalDuePaise: pageData.totalDuePaise.toInt(),
          currentPage: nextPageNum,
          isLoadingMore: false,
          clearLoadMoreError: true,
        ),
      );
    } on Object catch (error) {
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      state = AsyncData<DuesListState>(
        latest.copyWith(
          isLoadingMore: false,
          loadMoreError: ApiFailure.from(error),
        ),
      );
    }
  }

  Future<void> refresh() async {
    if (!ref.mounted) return;
    try {
      final fresh = await ref
          .read(duesRepositoryProvider)
          .fetchPage(filter: filter, page: 1);
      if (!ref.mounted) return;
      state = AsyncData<DuesListState>(
        DuesListState(
          items: List<AdminDueDto>.unmodifiable(fresh.items),
          total: fresh.total.toInt(),
          totalDuePaise: fresh.totalDuePaise.toInt(),
          currentPage: 1,
          pageSize: fresh.pageSize.toInt(),
        ),
      );
    } on Object catch (error, stackTrace) {
      if (ref.mounted && !state.hasValue) {
        state = AsyncError<DuesListState>(error, stackTrace);
      }
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading<DuesListState>();
    final next = await AsyncValue.guard(() async {
      final fresh = await ref
          .read(duesRepositoryProvider)
          .fetchPage(filter: filter, page: 1);
      return DuesListState(
        items: List<AdminDueDto>.unmodifiable(fresh.items),
        total: fresh.total.toInt(),
        totalDuePaise: fresh.totalDuePaise.toInt(),
        currentPage: 1,
        pageSize: fresh.pageSize.toInt(),
      );
    });
    if (ref.mounted) {
      state = next;
    }
  }
}
