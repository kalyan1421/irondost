import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../data/api_client.dart';
import 'notification_log_models.dart';
import 'notification_log_repository.dart';

final notifLogSearchDebounceProvider = Provider<Duration>(
  (_) => const Duration(milliseconds: 300),
);

@immutable
class NotificationLogState {
  const NotificationLogState({
    required this.items,
    required this.total,
    required this.currentPage,
    required this.pageSize,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<DeliveryDto> items;
  final int total;
  final int currentPage;
  final int pageSize;
  final bool isLoadingMore;
  final ApiFailure? loadMoreError;

  bool get hasMore => items.length < total;

  NotificationLogState copyWith({
    List<DeliveryDto>? items,
    int? total,
    int? currentPage,
    int? pageSize,
    bool? isLoadingMore,
    ApiFailure? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return NotificationLogState(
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

final notificationLogListProvider = AsyncNotifierProvider.autoDispose
    .family<NotificationLogNotifier, NotificationLogState, NotificationLogFilter>(
      NotificationLogNotifier.new,
    );

class NotificationLogNotifier extends AsyncNotifier<NotificationLogState> {
  NotificationLogNotifier(this.filter);

  final NotificationLogFilter filter;

  String _todayIso() => istToday(ref.read(istClockProvider)());

  @override
  Future<NotificationLogState> build() async {
    final repo = ref.watch(notificationLogRepositoryProvider);
    final todayIso = istToday(ref.watch(istClockProvider)());
    final firstPage = await repo.fetchDeliveries(
      filter: filter,
      todayIso: todayIso,
      page: 1,
    );
    return NotificationLogState(
      items: List<DeliveryDto>.unmodifiable(firstPage.items),
      total: firstPage.total.toInt(),
      currentPage: 1,
      pageSize: firstPage.pageSize.toInt(),
    );
  }

  Future<void> loadNextPage() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData<NotificationLogState>(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );

    final nextPageNum = current.currentPage + 1;
    try {
      final pageData = await ref
          .read(notificationLogRepositoryProvider)
          .fetchDeliveries(
            filter: filter,
            todayIso: _todayIso(),
            page: nextPageNum,
            pageSize: current.pageSize > 0
                ? current.pageSize
                : notificationLogPageSize,
          );
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      final seenIds = <String>{for (final item in latest.items) item.id};
      final merged = <DeliveryDto>[
        ...latest.items,
        for (final item in pageData.items)
          if (seenIds.add(item.id)) item,
      ];
      final resolvedTotal = pageData.total.toInt();
      final effectiveTotal = pageData.items.isEmpty
          ? merged.length
          : (resolvedTotal < merged.length ? merged.length : resolvedTotal);
      state = AsyncData<NotificationLogState>(
        latest.copyWith(
          items: List<DeliveryDto>.unmodifiable(merged),
          total: effectiveTotal,
          currentPage: nextPageNum,
          isLoadingMore: false,
          clearLoadMoreError: true,
        ),
      );
    } on Object catch (error) {
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      state = AsyncData<NotificationLogState>(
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
          .read(notificationLogRepositoryProvider)
          .fetchDeliveries(filter: filter, todayIso: _todayIso(), page: 1);
      if (!ref.mounted) return;
      state = AsyncData<NotificationLogState>(
        NotificationLogState(
          items: List<DeliveryDto>.unmodifiable(fresh.items),
          total: fresh.total.toInt(),
          currentPage: 1,
          pageSize: fresh.pageSize.toInt(),
        ),
      );
    } on Object catch (error, stackTrace) {
      if (ref.mounted && !state.hasValue) {
        state = AsyncError<NotificationLogState>(error, stackTrace);
      }
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading<NotificationLogState>();
    final next = await AsyncValue.guard(() async {
      final fresh = await ref
          .read(notificationLogRepositoryProvider)
          .fetchDeliveries(filter: filter, todayIso: _todayIso(), page: 1);
      return NotificationLogState(
        items: List<DeliveryDto>.unmodifiable(fresh.items),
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
