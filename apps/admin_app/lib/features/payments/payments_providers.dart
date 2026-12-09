import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import 'payments_models.dart';
import 'payments_repository.dart';

/// Debounce window for typing into the Payments search box.
final paymentsSearchDebounceProvider = Provider<Duration>(
  (_) => const Duration(milliseconds: 300),
);

@immutable
class PaymentsLedgerState {
  const PaymentsLedgerState({
    required this.items,
    required this.total,
    required this.totals,
    required this.currentPage,
    required this.pageSize,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<LedgerEntryDto> items;
  final int total;
  final LedgerTotalsDto totals;
  final int currentPage;
  final int pageSize;
  final bool isLoadingMore;
  final ApiFailure? loadMoreError;

  bool get hasMore => items.length < total;

  PaymentsLedgerState copyWith({
    List<LedgerEntryDto>? items,
    int? total,
    LedgerTotalsDto? totals,
    int? currentPage,
    int? pageSize,
    bool? isLoadingMore,
    ApiFailure? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return PaymentsLedgerState(
      items: items ?? this.items,
      total: total ?? this.total,
      totals: totals ?? this.totals,
      currentPage: currentPage ?? this.currentPage,
      pageSize: pageSize ?? this.pageSize,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError: clearLoadMoreError
          ? null
          : (loadMoreError ?? this.loadMoreError),
    );
  }
}

final paymentsLedgerProvider = AsyncNotifierProvider.autoDispose
    .family<PaymentsLedgerNotifier, PaymentsLedgerState, PaymentsLedgerFilter>(
      PaymentsLedgerNotifier.new,
    );

class PaymentsLedgerNotifier extends AsyncNotifier<PaymentsLedgerState> {
  PaymentsLedgerNotifier(this.filter);

  final PaymentsLedgerFilter filter;

  @override
  Future<PaymentsLedgerState> build() async {
    final repo = ref.watch(paymentsRepositoryProvider);
    final firstPage = await repo.fetchLedgerPage(filter: filter, page: 1);
    return PaymentsLedgerState(
      items: List<LedgerEntryDto>.unmodifiable(firstPage.items),
      total: firstPage.total.toInt(),
      totals: firstPage.totals,
      currentPage: 1,
      pageSize: firstPage.pageSize.toInt(),
    );
  }

  Future<void> loadNextPage() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData<PaymentsLedgerState>(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );

    final nextPageNum = current.currentPage + 1;
    try {
      final pageData = await ref
          .read(paymentsRepositoryProvider)
          .fetchLedgerPage(
            filter: filter,
            page: nextPageNum,
            pageSize: current.pageSize > 0
                ? current.pageSize
                : paymentsLedgerPageSize,
          );
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      final seenKeys = <String>{
        for (final item in latest.items) '${item.kind.json}-${item.id}',
      };
      final merged = <LedgerEntryDto>[
        ...latest.items,
        for (final item in pageData.items)
          if (seenKeys.add('${item.kind.json}-${item.id}')) item,
      ];
      final resolvedTotal = pageData.total.toInt();
      final effectiveTotal = pageData.items.isEmpty
          ? merged.length
          : (resolvedTotal < merged.length ? merged.length : resolvedTotal);
      state = AsyncData<PaymentsLedgerState>(
        latest.copyWith(
          items: List<LedgerEntryDto>.unmodifiable(merged),
          total: effectiveTotal,
          totals: pageData.totals,
          currentPage: nextPageNum,
          isLoadingMore: false,
          clearLoadMoreError: true,
        ),
      );
    } on Object catch (error) {
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      state = AsyncData<PaymentsLedgerState>(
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
          .read(paymentsRepositoryProvider)
          .fetchLedgerPage(filter: filter, page: 1);
      if (!ref.mounted) return;
      state = AsyncData<PaymentsLedgerState>(
        PaymentsLedgerState(
          items: List<LedgerEntryDto>.unmodifiable(fresh.items),
          total: fresh.total.toInt(),
          totals: fresh.totals,
          currentPage: 1,
          pageSize: fresh.pageSize.toInt(),
        ),
      );
    } on Object catch (error, stackTrace) {
      if (ref.mounted && !state.hasValue) {
        state = AsyncError<PaymentsLedgerState>(error, stackTrace);
      }
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading<PaymentsLedgerState>();
    final next = await AsyncValue.guard(() async {
      final fresh = await ref
          .read(paymentsRepositoryProvider)
          .fetchLedgerPage(filter: filter, page: 1);
      return PaymentsLedgerState(
        items: List<LedgerEntryDto>.unmodifiable(fresh.items),
        total: fresh.total.toInt(),
        totals: fresh.totals,
        currentPage: 1,
        pageSize: fresh.pageSize.toInt(),
      );
    });
    if (ref.mounted) {
      state = next;
    }
  }
}

final paymentMixProvider = FutureProvider.autoDispose
    .family<PaymentMixDto, PaymentDateRange>((ref, range) {
      return ref
          .watch(paymentsRepositoryProvider)
          .fetchPaymentMix(from: range.from, to: range.to);
    });

/// Fetches `GET /v1/admin/orders/{id}/payments` for Order Detail's Payments card.
/// Returns `null` if the endpoint fails so Order Detail falls back gracefully to `order.payments`.
final orderPaymentsProvider = FutureProvider.autoDispose
    .family<List<PaymentDto>?, String>((ref, orderId) async {
      try {
        return await ref
            .watch(paymentsRepositoryProvider)
            .listOrderPayments(orderId);
      } on Object {
        return null;
      }
    });
