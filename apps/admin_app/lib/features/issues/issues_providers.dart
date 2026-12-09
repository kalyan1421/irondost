import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import '../realtime/realtime.dart';
import '../today/today_providers.dart';
import 'issues_models.dart';
import 'issues_repository.dart';

/// Debounce window for typing into the Issues search box.
final issuesSearchDebounceProvider = Provider<Duration>(
  (_) => const Duration(milliseconds: 300),
);

@immutable
class IssuesListState {
  const IssuesListState({
    required this.items,
    required this.total,
    required this.currentPage,
    required this.pageSize,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<IssueDto> items;
  final int total;
  final int currentPage;
  final int pageSize;
  final bool isLoadingMore;
  final ApiFailure? loadMoreError;

  bool get hasMore => items.length < total;

  IssuesListState copyWith({
    List<IssueDto>? items,
    int? total,
    int? currentPage,
    int? pageSize,
    bool? isLoadingMore,
    ApiFailure? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return IssuesListState(
      items: items ?? this.items,
      total: total ?? this.total,
      currentPage: currentPage ?? this.currentPage,
      pageSize: pageSize ?? this.pageSize,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError: clearLoadMoreError
          ? null
          : (loadMoreError ?? this.loadMoreError),
    );
  }
}

final issuesListProvider = AsyncNotifierProvider.autoDispose
    .family<IssuesListNotifier, IssuesListState, IssuesFilter>(
      IssuesListNotifier.new,
    );

class IssuesListNotifier extends AsyncNotifier<IssuesListState> {
  IssuesListNotifier(this.filter);

  final IssuesFilter filter;

  @override
  Future<IssuesListState> build() async {
    final repo = ref.watch(issuesRepositoryProvider);

    ref.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (_, next) {
      if (!next.hasValue) return;
      final event = next.requireValue;
      if (event is IssueUpdatedEvent) {
        unawaited(refreshSilently());
      }
    });

    final firstPage = await repo.fetchPage(filter: filter, page: 1);
    return IssuesListState(
      items: List<IssueDto>.unmodifiable(firstPage.items),
      total: firstPage.total.toInt(),
      currentPage: 1,
      pageSize: firstPage.pageSize.toInt(),
    );
  }

  Future<void> refreshSilently() async {
    if (!ref.mounted) return;
    try {
      final fresh = await ref
          .read(issuesRepositoryProvider)
          .fetchPage(filter: filter, page: 1);
      if (!ref.mounted) return;
      state = AsyncData<IssuesListState>(
        IssuesListState(
          items: List<IssueDto>.unmodifiable(fresh.items),
          total: fresh.total.toInt(),
          currentPage: 1,
          pageSize: fresh.pageSize.toInt(),
        ),
      );
    } on Object {
      // Keep current list on transient realtime refresh error.
    }
  }

  Future<void> loadNextPage() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData<IssuesListState>(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );

    final nextPageNum = current.currentPage + 1;
    try {
      final pageData = await ref.read(issuesRepositoryProvider).fetchPage(
        filter: filter,
        page: nextPageNum,
        pageSize: current.pageSize > 0 ? current.pageSize : issuesPageSize,
      );
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      final seenIds = <String>{for (final item in latest.items) item.id};
      final merged = <IssueDto>[
        ...latest.items,
        for (final item in pageData.items)
          if (seenIds.add(item.id)) item,
      ];
      final resolvedTotal = pageData.total.toInt();
      final effectiveTotal = pageData.items.isEmpty
          ? merged.length
          : (resolvedTotal < merged.length ? merged.length : resolvedTotal);
      state = AsyncData<IssuesListState>(
        latest.copyWith(
          items: List<IssueDto>.unmodifiable(merged),
          total: effectiveTotal,
          currentPage: nextPageNum,
          isLoadingMore: false,
          clearLoadMoreError: true,
        ),
      );
    } on Object catch (error) {
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      state = AsyncData<IssuesListState>(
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
          .read(issuesRepositoryProvider)
          .fetchPage(filter: filter, page: 1);
      if (!ref.mounted) return;
      state = AsyncData<IssuesListState>(
        IssuesListState(
          items: List<IssueDto>.unmodifiable(fresh.items),
          total: fresh.total.toInt(),
          currentPage: 1,
          pageSize: fresh.pageSize.toInt(),
        ),
      );
    } on Object catch (error, stackTrace) {
      if (ref.mounted && !state.hasValue) {
        state = AsyncError<IssuesListState>(error, stackTrace);
      }
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading<IssuesListState>();
    final next = await AsyncValue.guard(() async {
      final fresh = await ref
          .read(issuesRepositoryProvider)
          .fetchPage(filter: filter, page: 1);
      return IssuesListState(
        items: List<IssueDto>.unmodifiable(fresh.items),
        total: fresh.total.toInt(),
        currentPage: 1,
        pageSize: fresh.pageSize.toInt(),
      );
    });
    if (ref.mounted) {
      state = next;
    }
  }
}

final issueDetailProvider = AsyncNotifierProvider.autoDispose
    .family<IssueDetailNotifier, IssueDto, String>(IssueDetailNotifier.new);

class IssueDetailNotifier extends AsyncNotifier<IssueDto> {
  IssueDetailNotifier(this.issueId);

  final String issueId;

  @override
  Future<IssueDto> build() async {
    final repo = ref.watch(issuesRepositoryProvider);

    ref.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (_, next) {
      if (!next.hasValue) return;
      final event = next.requireValue;
      if (event is IssueUpdatedEvent && event.issueId == issueId) {
        unawaited(refreshSilently());
      }
    });

    return repo.fetchIssue(issueId);
  }

  Future<void> refreshSilently() async {
    if (!ref.mounted) return;
    try {
      final fresh = await ref
          .read(issuesRepositoryProvider)
          .fetchIssue(issueId);
      if (ref.mounted) {
        state = AsyncData<IssueDto>(fresh);
      }
    } on Object {
      // Preserve current thread view on transient realtime refresh failure.
    }
  }

  Future<void> refresh() async {
    if (!ref.mounted) return;
    try {
      final fresh = await ref
          .read(issuesRepositoryProvider)
          .fetchIssue(issueId);
      if (ref.mounted) {
        state = AsyncData<IssueDto>(fresh);
      }
    } on Object catch (error, stackTrace) {
      if (ref.mounted && !state.hasValue) {
        state = AsyncError<IssueDto>(error, stackTrace);
      }
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading<IssueDto>();
    final next = await AsyncValue.guard(
      () => ref.read(issuesRepositoryProvider).fetchIssue(issueId),
    );
    if (ref.mounted) {
      state = next;
    }
  }

  Future<IssueDto> sendReply(String body) async {
    final updated = await ref
        .read(issuesRepositoryProvider)
        .sendReply(id: issueId, body: body);
    if (ref.mounted) {
      state = AsyncData<IssueDto>(updated);
      ref
        ..invalidate(issuesListProvider)
        ..invalidate(todayBoardProvider);
    }
    return updated;
  }

  Future<IssueDto> updateIssue(UpdateIssueDto body) async {
    final updated = await ref
        .read(issuesRepositoryProvider)
        .updateIssue(id: issueId, body: body);
    if (ref.mounted) {
      state = AsyncData<IssueDto>(updated);
      ref
        ..invalidate(issuesListProvider)
        ..invalidate(todayBoardProvider);
    }
    return updated;
  }
}

/// Fetches processed/pending refunds on the issue's order so a resolution can optionally link one.
final issueOrderRefundsProvider = FutureProvider.autoDispose
    .family<List<RefundDto>, String>((ref, orderId) async {
      try {
        final order = await ref
            .watch(issuesRepositoryProvider)
            .fetchOrderForIssue(orderId);
        return order.refunds ?? const <RefundDto>[];
      } on Object {
        return const <RefundDto>[];
      }
    });
