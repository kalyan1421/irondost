import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import 'referrals_repository.dart';

@immutable
class ReferralsListState {
  const ReferralsListState({
    required this.items,
    required this.total,
    required this.currentPage,
    required this.pageSize,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<AdminReferralDto> items;
  final int total;
  final int currentPage;
  final int pageSize;
  final bool isLoadingMore;
  final ApiFailure? loadMoreError;

  bool get hasMore => items.length < total;

  ReferralsListState copyWith({
    List<AdminReferralDto>? items,
    int? total,
    int? currentPage,
    int? pageSize,
    bool? isLoadingMore,
    ApiFailure? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return ReferralsListState(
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

final referralsListProvider = AsyncNotifierProvider.autoDispose
    .family<ReferralsListNotifier, ReferralsListState, ReferralStatus?>(
      ReferralsListNotifier.new,
    );

class ReferralsListNotifier extends AsyncNotifier<ReferralsListState> {
  ReferralsListNotifier(this.statusFilter);

  final ReferralStatus? statusFilter;

  @override
  Future<ReferralsListState> build() async {
    final repo = ref.watch(referralsRepositoryProvider);
    final firstPage = await repo.fetchReferrals(status: statusFilter, page: 1);
    return ReferralsListState(
      items: List<AdminReferralDto>.unmodifiable(firstPage.items),
      total: firstPage.total.toInt(),
      currentPage: 1,
      pageSize: firstPage.pageSize.toInt(),
    );
  }

  Future<void> loadNextPage() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData<ReferralsListState>(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );

    final nextPageNum = current.currentPage + 1;
    try {
      final pageData = await ref
          .read(referralsRepositoryProvider)
          .fetchReferrals(
            status: statusFilter,
            page: nextPageNum,
            pageSize: current.pageSize > 0
                ? current.pageSize
                : referralsPageSize,
          );
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      final seenIds = <String>{for (final item in latest.items) item.id};
      final merged = <AdminReferralDto>[
        ...latest.items,
        for (final item in pageData.items)
          if (seenIds.add(item.id)) item,
      ];
      final resolvedTotal = pageData.total.toInt();
      final effectiveTotal = pageData.items.isEmpty
          ? merged.length
          : (resolvedTotal < merged.length ? merged.length : resolvedTotal);
      state = AsyncData<ReferralsListState>(
        latest.copyWith(
          items: List<AdminReferralDto>.unmodifiable(merged),
          total: effectiveTotal,
          currentPage: nextPageNum,
          isLoadingMore: false,
          clearLoadMoreError: true,
        ),
      );
    } on Object catch (error) {
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      state = AsyncData<ReferralsListState>(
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
          .read(referralsRepositoryProvider)
          .fetchReferrals(status: statusFilter, page: 1);
      if (!ref.mounted) return;
      state = AsyncData<ReferralsListState>(
        ReferralsListState(
          items: List<AdminReferralDto>.unmodifiable(fresh.items),
          total: fresh.total.toInt(),
          currentPage: 1,
          pageSize: fresh.pageSize.toInt(),
        ),
      );
    } on Object catch (error, stackTrace) {
      if (ref.mounted && !state.hasValue) {
        state = AsyncError<ReferralsListState>(error, stackTrace);
      }
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading<ReferralsListState>();
    final next = await AsyncValue.guard(() async {
      final fresh = await ref
          .read(referralsRepositoryProvider)
          .fetchReferrals(status: statusFilter, page: 1);
      return ReferralsListState(
        items: List<AdminReferralDto>.unmodifiable(fresh.items),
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
