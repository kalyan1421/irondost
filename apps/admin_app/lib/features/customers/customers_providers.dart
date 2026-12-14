import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import '../dues/dues_providers.dart';
import '../orders/orders_providers.dart';
import '../today/today_providers.dart';
import 'customers_repository.dart';

/// Debounce window for typing into the Customers search box.
final customersSearchDebounceProvider = Provider<Duration>(
  (_) => const Duration(milliseconds: 300),
);

@immutable
class CustomersListState {
  const CustomersListState({
    required this.items,
    required this.total,
    required this.currentPage,
    required this.pageSize,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<CustomerListItemDto> items;
  final int total;
  final int currentPage;
  final int pageSize;
  final bool isLoadingMore;
  final ApiFailure? loadMoreError;

  bool get hasMore => items.length < total;

  CustomersListState copyWith({
    List<CustomerListItemDto>? items,
    int? total,
    int? currentPage,
    int? pageSize,
    bool? isLoadingMore,
    ApiFailure? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return CustomersListState(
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

final customersListProvider = AsyncNotifierProvider.autoDispose
    .family<CustomersListNotifier, CustomersListState, String>(
      CustomersListNotifier.new,
    );

class CustomersListNotifier extends AsyncNotifier<CustomersListState> {
  CustomersListNotifier(this.search);

  final String search;

  @override
  Future<CustomersListState> build() async {
    final repo = ref.watch(customersRepositoryProvider);
    final firstPage = await repo.fetchCustomers(search: search, page: 1);
    return CustomersListState(
      items: List<CustomerListItemDto>.unmodifiable(firstPage.items),
      total: firstPage.total.toInt(),
      currentPage: 1,
      pageSize: firstPage.pageSize.toInt(),
    );
  }

  Future<void> loadNextPage() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData<CustomersListState>(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );

    final nextPageNum = current.currentPage + 1;
    try {
      final pageData = await ref
          .read(customersRepositoryProvider)
          .fetchCustomers(
            search: search,
            page: nextPageNum,
            pageSize: current.pageSize > 0
                ? current.pageSize
                : customersPageSize,
          );
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      final seenIds = <String>{for (final item in latest.items) item.id};
      final merged = <CustomerListItemDto>[
        ...latest.items,
        for (final item in pageData.items)
          if (seenIds.add(item.id)) item,
      ];
      final resolvedTotal = pageData.total.toInt();
      final effectiveTotal = pageData.items.isEmpty
          ? merged.length
          : (resolvedTotal < merged.length ? merged.length : resolvedTotal);
      state = AsyncData<CustomersListState>(
        latest.copyWith(
          items: List<CustomerListItemDto>.unmodifiable(merged),
          total: effectiveTotal,
          currentPage: nextPageNum,
          isLoadingMore: false,
          clearLoadMoreError: true,
        ),
      );
    } on Object catch (error) {
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      state = AsyncData<CustomersListState>(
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
          .read(customersRepositoryProvider)
          .fetchCustomers(search: search, page: 1);
      if (!ref.mounted) return;
      state = AsyncData<CustomersListState>(
        CustomersListState(
          items: List<CustomerListItemDto>.unmodifiable(fresh.items),
          total: fresh.total.toInt(),
          currentPage: 1,
          pageSize: fresh.pageSize.toInt(),
        ),
      );
    } on Object catch (error, stackTrace) {
      if (ref.mounted && !state.hasValue) {
        state = AsyncError<CustomersListState>(error, stackTrace);
      }
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading<CustomersListState>();
    final next = await AsyncValue.guard(() async {
      final fresh = await ref
          .read(customersRepositoryProvider)
          .fetchCustomers(search: search, page: 1);
      return CustomersListState(
        items: List<CustomerListItemDto>.unmodifiable(fresh.items),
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

final customerDetailProvider = AsyncNotifierProvider.autoDispose
    .family<CustomerDetailNotifier, CustomerDetailDto, String>(
      CustomerDetailNotifier.new,
    );

class CustomerDetailNotifier extends AsyncNotifier<CustomerDetailDto> {
  CustomerDetailNotifier(this.customerId);

  final String customerId;

  @override
  Future<CustomerDetailDto> build() async {
    final repo = ref.watch(customersRepositoryProvider);
    return repo.fetchCustomer(customerId);
  }

  Future<void> refresh() async {
    if (!ref.mounted) return;
    try {
      final fresh = await ref
          .read(customersRepositoryProvider)
          .fetchCustomer(customerId);
      if (ref.mounted) {
        state = AsyncData<CustomerDetailDto>(fresh);
      }
    } on Object catch (error, stackTrace) {
      if (ref.mounted && !state.hasValue) {
        state = AsyncError<CustomerDetailDto>(error, stackTrace);
      }
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading<CustomerDetailDto>();
    final next = await AsyncValue.guard(
      () => ref.read(customersRepositoryProvider).fetchCustomer(customerId),
    );
    if (ref.mounted) {
      state = next;
    }
  }

  Future<void> applyProfileUpdate() async {
    ref
      ..invalidate(customersListProvider)
      ..invalidate(todayBoardProvider)
      ..invalidate(ordersListProvider)
      ..invalidate(duesListProvider);
    await refresh();
  }

  Future<void> toggleTestAccount(bool nextIsTest) async {
    await ref
        .read(customersRepositoryProvider)
        .updateCustomer(
          id: customerId,
          body: UpdateCustomerDto(isTest: nextIsTest),
        );
    ref.invalidate(customersListProvider);
    await refresh();
  }

  Future<void> deleteAccount() async {
    await ref.read(customersRepositoryProvider).deleteCustomer(customerId);
    if (ref.mounted) {
      ref
        ..invalidate(customersListProvider)
        ..invalidate(todayBoardProvider)
        ..invalidate(ordersListProvider)
        ..invalidate(duesSummaryProvider)
        ..invalidate(duesListProvider);
    }
  }
}

final customerAddressesProvider = FutureProvider.autoDispose
    .family<List<AddressDto>, String>((ref, customerId) {
      return ref.watch(customersRepositoryProvider).listAddresses(customerId);
    });

final customerDuesProvider = FutureProvider.autoDispose
    .family<List<OrderDto>, String>((ref, customerId) {
      return ref
          .watch(customersRepositoryProvider)
          .fetchCustomerDuesOrders(customerId);
    });

@immutable
class CustomerOrdersState {
  const CustomerOrdersState({
    required this.items,
    required this.total,
    required this.currentPage,
    required this.pageSize,
    this.isLoadingMore = false,
  });

  final List<OrderDto> items;
  final int total;
  final int currentPage;
  final int pageSize;
  final bool isLoadingMore;

  bool get hasMore => items.length < total;
}

final customerOrdersProvider = AsyncNotifierProvider.autoDispose
    .family<CustomerOrdersNotifier, CustomerOrdersState, String>(
      CustomerOrdersNotifier.new,
    );

class CustomerOrdersNotifier extends AsyncNotifier<CustomerOrdersState> {
  CustomerOrdersNotifier(this.customerId);

  final String customerId;

  @override
  Future<CustomerOrdersState> build() async {
    final page = await ref
        .watch(customersRepositoryProvider)
        .fetchCustomerOrders(customerId: customerId, page: 1);
    return CustomerOrdersState(
      items: List<OrderDto>.unmodifiable(page.items),
      total: page.total.toInt(),
      currentPage: 1,
      pageSize: page.pageSize.toInt(),
    );
  }

  Future<void> loadNextPage() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData<CustomerOrdersState>(
      CustomerOrdersState(
        items: current.items,
        total: current.total,
        currentPage: current.currentPage,
        pageSize: current.pageSize,
        isLoadingMore: true,
      ),
    );

    final nextPageNum = current.currentPage + 1;
    try {
      final pageData = await ref
          .read(customersRepositoryProvider)
          .fetchCustomerOrders(
            customerId: customerId,
            page: nextPageNum,
            pageSize: current.pageSize > 0
                ? current.pageSize
                : customerOrdersPageSize,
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
      final effectiveTotal = pageData.items.isEmpty
          ? merged.length
          : (resolvedTotal < merged.length ? merged.length : resolvedTotal);
      state = AsyncData<CustomerOrdersState>(
        CustomerOrdersState(
          items: List<OrderDto>.unmodifiable(merged),
          total: effectiveTotal,
          currentPage: nextPageNum,
          pageSize: latest.pageSize,
        ),
      );
    } on Object {
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      state = AsyncData<CustomerOrdersState>(
        CustomerOrdersState(
          items: latest.items,
          total: latest.total,
          currentPage: latest.currentPage,
          pageSize: latest.pageSize,
        ),
      );
    }
  }
}
