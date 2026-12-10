import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import 'insights_models.dart';
import 'insights_repository.dart';

final insightsReportProvider = AsyncNotifierProvider.autoDispose
    .family<InsightsReportNotifier, InsightsDto, InsightsDateRange>(
      InsightsReportNotifier.new,
    );

class InsightsReportNotifier extends AsyncNotifier<InsightsDto> {
  InsightsReportNotifier(this.range);

  final InsightsDateRange range;

  @override
  Future<InsightsDto> build() {
    return ref.watch(insightsRepositoryProvider).fetchInsights(range);
  }

  Future<void> refresh() async {
    if (!ref.mounted) return;
    try {
      final fresh = await ref
          .read(insightsRepositoryProvider)
          .fetchInsights(range);
      if (ref.mounted) {
        state = AsyncData<InsightsDto>(fresh);
      }
    } on Object catch (error, stackTrace) {
      if (ref.mounted && !state.hasValue) {
        state = AsyncError<InsightsDto>(error, stackTrace);
      }
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading<InsightsDto>();
    final next = await AsyncValue.guard(
      () => ref.read(insightsRepositoryProvider).fetchInsights(range),
    );
    if (ref.mounted) {
      state = next;
    }
  }
}

@immutable
class LapsedCustomersState {
  const LapsedCustomersState({
    required this.items,
    required this.total,
    required this.currentPage,
    required this.pageSize,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<LapsedCustomerDto> items;
  final int total;
  final int currentPage;
  final int pageSize;
  final bool isLoadingMore;
  final ApiFailure? loadMoreError;

  bool get hasMore => items.length < total;

  LapsedCustomersState copyWith({
    List<LapsedCustomerDto>? items,
    int? total,
    int? currentPage,
    int? pageSize,
    bool? isLoadingMore,
    ApiFailure? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return LapsedCustomersState(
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

final lapsedCustomersProvider = AsyncNotifierProvider.autoDispose
    .family<LapsedCustomersNotifier, LapsedCustomersState, Days>(
      LapsedCustomersNotifier.new,
    );

class LapsedCustomersNotifier extends AsyncNotifier<LapsedCustomersState> {
  LapsedCustomersNotifier(this.days);

  final Days days;

  @override
  Future<LapsedCustomersState> build() async {
    final repo = ref.watch(insightsRepositoryProvider);
    final firstPage = await repo.fetchLapsed(days: days, page: 1);
    return LapsedCustomersState(
      items: List<LapsedCustomerDto>.unmodifiable(firstPage.items),
      total: firstPage.total.toInt(),
      currentPage: 1,
      pageSize: firstPage.pageSize.toInt(),
    );
  }

  Future<void> loadNextPage() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData<LapsedCustomersState>(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );

    final nextPageNum = current.currentPage + 1;
    try {
      final pageData = await ref
          .read(insightsRepositoryProvider)
          .fetchLapsed(
            days: days,
            page: nextPageNum,
            pageSize: current.pageSize > 0
                ? current.pageSize
                : lapsedCustomersPageSize,
          );
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      final seenIds = <String>{for (final item in latest.items) item.id};
      final merged = <LapsedCustomerDto>[
        ...latest.items,
        for (final item in pageData.items)
          if (seenIds.add(item.id)) item,
      ];
      final resolvedTotal = pageData.total.toInt();
      final effectiveTotal = pageData.items.isEmpty
          ? merged.length
          : (resolvedTotal < merged.length ? merged.length : resolvedTotal);
      state = AsyncData<LapsedCustomersState>(
        latest.copyWith(
          items: List<LapsedCustomerDto>.unmodifiable(merged),
          total: effectiveTotal,
          currentPage: nextPageNum,
          isLoadingMore: false,
          clearLoadMoreError: true,
        ),
      );
    } on Object catch (error) {
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      state = AsyncData<LapsedCustomersState>(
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
          .read(insightsRepositoryProvider)
          .fetchLapsed(days: days, page: 1);
      if (!ref.mounted) return;
      state = AsyncData<LapsedCustomersState>(
        LapsedCustomersState(
          items: List<LapsedCustomerDto>.unmodifiable(fresh.items),
          total: fresh.total.toInt(),
          currentPage: 1,
          pageSize: fresh.pageSize.toInt(),
        ),
      );
    } on Object catch (error, stackTrace) {
      if (ref.mounted && !state.hasValue) {
        state = AsyncError<LapsedCustomersState>(error, stackTrace);
      }
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading<LapsedCustomersState>();
    final next = await AsyncValue.guard(() async {
      final fresh = await ref
          .read(insightsRepositoryProvider)
          .fetchLapsed(days: days, page: 1);
      return LapsedCustomersState(
        items: List<LapsedCustomerDto>.unmodifiable(fresh.items),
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
