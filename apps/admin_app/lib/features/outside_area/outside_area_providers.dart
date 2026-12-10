import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import 'outside_area_repository.dart';

@immutable
class OutsideAreaState {
  const OutsideAreaState({
    required this.openTotal,
    required this.bands,
    required this.areas,
    required this.items,
    required this.total,
    required this.currentPage,
    required this.pageSize,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final int openTotal;
  final List<AreaInterestBandTotalDto> bands;
  final List<AreaInterestGroupDto> areas;
  final List<AreaInterestItemDto> items;
  final int total;
  final int currentPage;
  final int pageSize;
  final bool isLoadingMore;
  final ApiFailure? loadMoreError;

  bool get hasMore => items.length < total;

  int countForBand(DistanceBand band) {
    for (final entry in bands) {
      if (entry.band == band) return entry.count.toInt();
    }
    return 0;
  }

  OutsideAreaState copyWith({
    int? openTotal,
    List<AreaInterestBandTotalDto>? bands,
    List<AreaInterestGroupDto>? areas,
    List<AreaInterestItemDto>? items,
    int? total,
    int? currentPage,
    int? pageSize,
    bool? isLoadingMore,
    ApiFailure? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return OutsideAreaState(
      openTotal: openTotal ?? this.openTotal,
      bands: bands ?? this.bands,
      areas: areas ?? this.areas,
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

final outsideAreaProvider = AsyncNotifierProvider.autoDispose
    .family<OutsideAreaNotifier, OutsideAreaState, AreaInterestStatus>(
      OutsideAreaNotifier.new,
    );

class OutsideAreaNotifier extends AsyncNotifier<OutsideAreaState> {
  OutsideAreaNotifier(this.statusFilter);

  final AreaInterestStatus statusFilter;

  static OutsideAreaState _fromDto(AreaInterestOverviewDto dto) {
    return OutsideAreaState(
      openTotal: dto.openTotal.toInt(),
      bands: List<AreaInterestBandTotalDto>.unmodifiable(dto.bands),
      areas: List<AreaInterestGroupDto>.unmodifiable(dto.areas),
      items: List<AreaInterestItemDto>.unmodifiable(dto.items),
      total: dto.total.toInt(),
      currentPage: 1,
      pageSize: dto.pageSize.toInt(),
    );
  }

  @override
  Future<OutsideAreaState> build() async {
    final dto = await ref
        .watch(outsideAreaRepositoryProvider)
        .fetchOverview(status: statusFilter, page: 1);
    return _fromDto(dto);
  }

  Future<void> loadNextPage() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData<OutsideAreaState>(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );

    final nextPageNum = current.currentPage + 1;
    try {
      final pageData = await ref
          .read(outsideAreaRepositoryProvider)
          .fetchOverview(
            status: statusFilter,
            page: nextPageNum,
            pageSize: current.pageSize > 0
                ? current.pageSize
                : outsideAreaPageSize,
          );
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      final seenIds = <String>{for (final item in latest.items) item.id};
      final merged = <AreaInterestItemDto>[
        ...latest.items,
        for (final item in pageData.items)
          if (seenIds.add(item.id)) item,
      ];
      final resolvedTotal = pageData.total.toInt();
      final effectiveTotal = pageData.items.isEmpty
          ? merged.length
          : (resolvedTotal < merged.length ? merged.length : resolvedTotal);
      state = AsyncData<OutsideAreaState>(
        latest.copyWith(
          openTotal: pageData.openTotal.toInt(),
          bands: List<AreaInterestBandTotalDto>.unmodifiable(pageData.bands),
          areas: List<AreaInterestGroupDto>.unmodifiable(pageData.areas),
          items: List<AreaInterestItemDto>.unmodifiable(merged),
          total: effectiveTotal,
          currentPage: nextPageNum,
          isLoadingMore: false,
          clearLoadMoreError: true,
        ),
      );
    } on Object catch (error) {
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      state = AsyncData<OutsideAreaState>(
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
          .read(outsideAreaRepositoryProvider)
          .fetchOverview(status: statusFilter, page: 1);
      if (!ref.mounted) return;
      state = AsyncData<OutsideAreaState>(_fromDto(fresh));
    } on Object catch (error, stackTrace) {
      if (ref.mounted && !state.hasValue) {
        state = AsyncError<OutsideAreaState>(error, stackTrace);
      }
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading<OutsideAreaState>();
    final next = await AsyncValue.guard(() async {
      final fresh = await ref
          .read(outsideAreaRepositoryProvider)
          .fetchOverview(status: statusFilter, page: 1);
      return _fromDto(fresh);
    });
    if (ref.mounted) {
      state = next;
    }
  }
}
