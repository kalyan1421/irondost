import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import '../realtime/realtime.dart';
import 'orders_filter.dart';
import 'orders_repository.dart';

/// Debounce window for typing into the Orders search box.
final ordersSearchDebounceProvider = Provider<Duration>(
  (_) => const Duration(milliseconds: 300),
);

/// Debounce window for coalescing `order.updated` live events on `/orders`.
final ordersRealtimeDebounceProvider = Provider<Duration>(
  (_) => const Duration(milliseconds: 300),
);

@immutable
class OrdersListState {
  const OrdersListState({
    required this.items,
    required this.total,
    required this.currentPage,
    required this.pageSize,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<OrderDto> items;
  final int total;
  final int currentPage;
  final int pageSize;
  final bool isLoadingMore;
  final ApiFailure? loadMoreError;

  bool get hasMore => items.length < total;

  OrdersListState copyWith({
    List<OrderDto>? items,
    int? total,
    int? currentPage,
    int? pageSize,
    bool? isLoadingMore,
    ApiFailure? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return OrdersListState(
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

final ordersListProvider = AsyncNotifierProvider.autoDispose
    .family<OrdersListNotifier, OrdersListState, OrdersFilter>(
      OrdersListNotifier.new,
    );

class OrdersListNotifier extends AsyncNotifier<OrdersListState> {
  OrdersListNotifier(this.filter);

  final OrdersFilter filter;
  Timer? _realtimeTimer;

  @override
  Future<OrdersListState> build() async {
    final repo = ref.watch(ordersRepositoryProvider);
    final debounce = ref.watch(ordersRealtimeDebounceProvider);

    ref.onDispose(() {
      _realtimeTimer?.cancel();
      _realtimeTimer = null;
    });

    ref.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (_, next) {
      if (!next.hasValue) return;
      final event = next.requireValue;
      if (event is OrderUpdatedEvent ||
          (filter.openIssues && event is IssueUpdatedEvent)) {
        _realtimeTimer?.cancel();
        _realtimeTimer = Timer(debounce, () {
          unawaited(refreshSilently());
        });
      }
    });

    final firstPage = await repo.fetchPage(filter: filter, page: 1);
    return OrdersListState(
      items: List<OrderDto>.unmodifiable(firstPage.items),
      total: firstPage.total.toInt(),
      currentPage: 1,
      pageSize: firstPage.pageSize.toInt(),
    );
  }

  /// Appends the next page when `hasMore` is true.
  Future<void> loadNextPage() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData<OrdersListState>(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );

    final nextPageNum = current.currentPage + 1;
    try {
      final pageData = await ref
          .read(ordersRepositoryProvider)
          .fetchPage(
            filter: filter,
            page: nextPageNum,
            pageSize: current.pageSize > 0
                ? current.pageSize
                : ordersPageSize,
          );
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      final seenIds = <String>{for (final item in latest.items) item.id};
      final merged = <OrderDto>[
        ...latest.items,
        for (final item in pageData.items)
          if (seenIds.add(item.id)) item,
      ];
      final resolvedTotal = pageData.total.toInt();
      // If the server returned 0 new items, cap total to merged.length so we don't loop infinitely.
      final effectiveTotal = pageData.items.isEmpty
          ? merged.length
          : (resolvedTotal < merged.length ? merged.length : resolvedTotal);
      state = AsyncData<OrdersListState>(
        latest.copyWith(
          items: List<OrderDto>.unmodifiable(merged),
          total: effectiveTotal,
          currentPage: nextPageNum,
          isLoadingMore: false,
          clearLoadMoreError: true,
        ),
      );
    } on Object catch (error) {
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      state = AsyncData<OrdersListState>(
        latest.copyWith(
          isLoadingMore: false,
          loadMoreError: ApiFailure.from(error),
        ),
      );
    }
  }

  /// Refreshes page 1 silently on `order.updated` without switching to [AsyncLoading].
  Future<void> refreshSilently() async {
    if (!ref.mounted) return;
    try {
      final fresh = await ref
          .read(ordersRepositoryProvider)
          .fetchPage(filter: filter, page: 1);
      if (!ref.mounted) return;
      state = AsyncData<OrdersListState>(
        OrdersListState(
          items: List<OrderDto>.unmodifiable(fresh.items),
          total: fresh.total.toInt(),
          currentPage: 1,
          pageSize: fresh.pageSize.toInt(),
        ),
      );
    } on Object {
      // Keep existing list on screen during transient live-refresh failures.
    }
  }

  /// Pull-to-refresh handler.
  Future<void> refresh() async {
    if (!ref.mounted) return;
    try {
      final fresh = await ref
          .read(ordersRepositoryProvider)
          .fetchPage(filter: filter, page: 1);
      if (!ref.mounted) return;
      state = AsyncData<OrdersListState>(
        OrdersListState(
          items: List<OrderDto>.unmodifiable(fresh.items),
          total: fresh.total.toInt(),
          currentPage: 1,
          pageSize: fresh.pageSize.toInt(),
        ),
      );
    } on Object catch (error, stackTrace) {
      if (ref.mounted && !state.hasValue) {
        state = AsyncError<OrdersListState>(error, stackTrace);
      }
    }
  }

  /// Explicit Retry button from [ErrorState].
  Future<void> retry() async {
    state = const AsyncLoading<OrdersListState>();
    final next = await AsyncValue.guard(() async {
      final fresh = await ref
          .read(ordersRepositoryProvider)
          .fetchPage(filter: filter, page: 1);
      return OrdersListState(
        items: List<OrderDto>.unmodifiable(fresh.items),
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
