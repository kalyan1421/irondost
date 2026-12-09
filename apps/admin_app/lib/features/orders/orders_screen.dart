import 'dart:async';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/format.dart';
import '../../core/order_status_ui.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/empty_state.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/status_chip.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../order_detail/order_detail_screen.dart';
import 'orders_filter.dart';
import 'orders_filter_sheets.dart';
import 'orders_providers.dart';

/// Orders tab (`/orders`): tabs, debounced search, filter chips, infinite paging, pull-to-refresh, and live updates.
class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({
    super.key,
    this.queryParameters = const <String, String>{},
  });

  final Map<String, String> queryParameters;

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  late OrdersFilter _filter;
  late final TextEditingController _searchController;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _filter = OrdersFilter.fromQueryParameters(widget.queryParameters);
    _searchController = TextEditingController(text: _filter.search);
  }

  @override
  void didUpdateWidget(covariant OrdersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!mapEquals(oldWidget.queryParameters, widget.queryParameters)) {
      _searchDebounce?.cancel();
      final next = OrdersFilter.fromQueryParameters(widget.queryParameters);
      _filter = next;
      if (_searchController.text != next.search) {
        _searchController.text = next.search;
      }
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String raw) {
    _searchDebounce?.cancel();
    setState(() {});
    final delay = ref.read(ordersSearchDebounceProvider);
    _searchDebounce = Timer(delay, () {
      if (!mounted) return;
      final next = _filter.withSearch(raw);
      if (next != _filter) {
        setState(() => _filter = next);
      }
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _filter = _filter.withSearch(''));
  }

  void _applyFilter(OrdersFilter next) {
    _searchDebounce?.cancel();
    final synced = next.withSearch(_searchController.text);
    setState(() => _filter = synced);
  }

  void _clearAllFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _filter = _filter.clearAll());
  }

  Future<void> _openOverduePicker() async {
    final picked = await showOrdersOverdueSheet(
      context,
      current: _filter.overdue,
    );
    if (picked == null || !mounted) return;
    _applyFilter(_filter.selectOverdue(picked()));
  }

  Future<void> _openStatusPicker() async {
    final picked = await showOrdersSingleStatusSheet(
      context,
      current: _filter.singleStatus,
    );
    if (picked == null || !mounted) return;
    _applyFilter(_filter.selectSingleStatus(picked()));
  }

  Future<void> _openDatePicker() async {
    final today = istToday(ref.read(istClockProvider)());
    final picked = await showOrdersDateSheet(
      context,
      initialType: _filter.dateType,
      initialFrom: _filter.dateFrom,
      initialTo: _filter.dateTo,
      todayIso: today,
    );
    if (picked == null || !mounted) return;
    _applyFilter(
      _filter.setDateRange(
        type: picked.type,
        from: picked.from,
        to: picked.to,
      ),
    );
  }

  void _openOrderDetail(String orderId) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      unawaited(router.push(AdminRoutes.orderDetail(orderId)));
    } else {
      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => OrderDetailScreen(orderId: orderId),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final asyncOrders = ref.watch(ordersListProvider(_filter));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabOrders)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _OrdersControlsBar(
            filter: _filter,
            searchController: _searchController,
            onSearchChanged: _onSearchChanged,
            onClearSearch: _clearSearch,
            onSelectTab: (tab) => _applyFilter(_filter.selectTab(tab)),
            onToggleRefundDue: () => _applyFilter(_filter.toggleRefundDue()),
            onToggleApprovalPending: () =>
                _applyFilter(_filter.toggleApprovalPending()),
            onToggleExpress: () => _applyFilter(_filter.toggleExpress()),
            onToggleUnpaid: () => _applyFilter(_filter.toggleUnpaid()),
            onOpenOverdue: () => unawaited(_openOverduePicker()),
            onOpenStatus: () => unawaited(_openStatusPicker()),
            onOpenDates: () => unawaited(_openDatePicker()),
            onClearOpenIssues: () => _applyFilter(_filter.clearOpenIssues()),
            onClearUndeliveredAlerts: () =>
                _applyFilter(_filter.clearUndeliveredAlerts()),
            onClearAll: _clearAllFilters,
          ),
          Expanded(
            child: switch (asyncOrders) {
              AsyncData<OrdersListState>(:final value) =>
                value.items.isEmpty
                    ? RefreshIndicator(
                        onRefresh: () => ref
                            .read(ordersListProvider(_filter).notifier)
                            .refresh(),
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            EmptyState(
                              icon: Icons.receipt_long_outlined,
                              title: _filter.isFiltered
                                  ? l10n.ordersFilteredEmptyTitle
                                  : l10n.ordersEmptyTitle,
                              body: _filter.isFiltered
                                  ? l10n.ordersFilteredEmptyBody
                                  : l10n.ordersEmptyBody,
                              action: _filter.isFiltered
                                  ? OutlinedButton(
                                      key: const ValueKey<String>(
                                        'orders-empty-clear-filters',
                                      ),
                                      onPressed: _clearAllFilters,
                                      child: Text(
                                        l10n.ordersClearFiltersButton,
                                      ),
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      )
                    : _OrdersListView(
                        state: value,
                        onRefresh: () => ref
                            .read(ordersListProvider(_filter).notifier)
                            .refresh(),
                        onLoadMore: () => unawaited(
                          ref
                              .read(ordersListProvider(_filter).notifier)
                              .loadNextPage(),
                        ),
                        onOpenOrder: _openOrderDetail,
                      ),
              AsyncError<OrdersListState>(:final error) => ErrorState(
                body: ApiFailure.from(error).userMessage(l10n),
                onRetry: () => unawaited(
                  ref.read(ordersListProvider(_filter).notifier).retry(),
                ),
              ),
              _ => const _OrdersLoadingSkeleton(),
            },
          ),
        ],
      ),
    );
  }
}

class _OrdersControlsBar extends StatelessWidget {
  const _OrdersControlsBar({
    required this.filter,
    required this.searchController,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onSelectTab,
    required this.onToggleRefundDue,
    required this.onToggleApprovalPending,
    required this.onToggleExpress,
    required this.onToggleUnpaid,
    required this.onOpenOverdue,
    required this.onOpenStatus,
    required this.onOpenDates,
    required this.onClearOpenIssues,
    required this.onClearUndeliveredAlerts,
    required this.onClearAll,
  });

  final OrdersFilter filter;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<OrdersTab> onSelectTab;
  final VoidCallback onToggleRefundDue;
  final VoidCallback onToggleApprovalPending;
  final VoidCallback onToggleExpress;
  final VoidCallback onToggleUnpaid;
  final VoidCallback onOpenOverdue;
  final VoidCallback onOpenStatus;
  final VoidCallback onOpenDates;
  final VoidCallback onClearOpenIssues;
  final VoidCallback onClearUndeliveredAlerts;
  final VoidCallback onClearAll;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;

    final overdueLabel = switch (filter.overdue) {
      Overdue.pickup => l10n.ordersFilterPickupOverdue,
      Overdue.delivery => l10n.ordersFilterReturnOverdue,
      null || Overdue.$unknown => l10n.ordersFilterLateOrders,
    };

    final statusLabel = filter.singleStatus == null
        ? l10n.ordersFilterStatus
        : orderStatusPresentation(filter.singleStatus!, l10n).$1;

    String dateChipLabel = l10n.ordersFilterDates;
    if (filter.hasDateFilter) {
      final range =
          filter.dateFrom.isNotEmpty && filter.dateTo.isNotEmpty
          ? '${formatCalendarDate(filter.dateFrom)} – ${formatCalendarDate(filter.dateTo)}'
          : filter.dateFrom.isNotEmpty
          ? '≥ ${formatCalendarDate(filter.dateFrom)}'
          : '≤ ${formatCalendarDate(filter.dateTo)}';
      dateChipLabel = l10n.ordersDateChipRange(
        filter.dateType.label(l10n),
        range,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.page,
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              IdSpace.s4,
              IdSpace.s1,
              IdSpace.s4,
              IdSpace.s2,
            ),
            child: TextField(
              key: const ValueKey<String>('orders-search-input'),
              controller: searchController,
              textInputAction: TextInputAction.search,
              onChanged: onSearchChanged,
              decoration: InputDecoration(
                hintText: l10n.ordersSearchHint,
                prefixIcon: Icon(
                  Icons.search,
                  size: IdSize.iconMd,
                  color: c.textMuted,
                ),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        key: const ValueKey<String>('orders-search-clear'),
                        tooltip: l10n.ordersSearchClearTooltip,
                        onPressed: onClearSearch,
                        icon: const Icon(Icons.close, size: IdSize.iconMd),
                      )
                    : null,
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: IdSpace.s4),
            child: Row(
              children: [
                for (final (i, tab) in OrdersTab.values.indexed) ...[
                  if (i > 0) const SizedBox(width: IdSpace.s2),
                  _FilterPill(
                    pillKey: ValueKey<String>('orders-tab-${tab.key}'),
                    label: tab.label(l10n),
                    selected: filter.tab == tab,
                    onTap: () => onSelectTab(tab),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: IdSpace.s2),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(
              IdSpace.s4,
              0,
              IdSpace.s4,
              IdSpace.s2,
            ),
            child: Row(
              children: [
                if (filter.openIssues) ...[
                  _FilterPill(
                    pillKey: const ValueKey<String>(
                      'orders-filter-open-issues',
                    ),
                    label: l10n.todayAttentionOpenIssues,
                    selected: true,
                    icon: Icons.close,
                    onTap: onClearOpenIssues,
                  ),
                  const SizedBox(width: IdSpace.s2),
                ],
                if (filter.undeliveredAlerts) ...[
                  _FilterPill(
                    pillKey: const ValueKey<String>(
                      'orders-filter-undelivered-alerts',
                    ),
                    label: l10n.todayAttentionUndeliveredAlerts,
                    selected: true,
                    icon: Icons.close,
                    onTap: onClearUndeliveredAlerts,
                  ),
                  const SizedBox(width: IdSpace.s2),
                ],
                _FilterPill(
                  pillKey: const ValueKey<String>('orders-filter-refund-due'),
                  label: l10n.ordersFilterRefundDue,
                  selected: filter.refundDue,
                  onTap: onToggleRefundDue,
                ),
                const SizedBox(width: IdSpace.s2),
                _FilterPill(
                  pillKey: const ValueKey<String>(
                    'orders-filter-approval-pending',
                  ),
                  label: l10n.ordersFilterApprovalPending,
                  selected: filter.approvalPending,
                  onTap: onToggleApprovalPending,
                ),
                const SizedBox(width: IdSpace.s2),
                _FilterPill(
                  pillKey: const ValueKey<String>('orders-filter-express'),
                  label: l10n.commonExpress,
                  selected: filter.express,
                  icon: Icons.bolt,
                  onTap: onToggleExpress,
                ),
                const SizedBox(width: IdSpace.s2),
                _FilterPill(
                  pillKey: const ValueKey<String>('orders-filter-unpaid'),
                  label: l10n.ordersFilterBalanceDue,
                  selected: filter.unpaid,
                  onTap: onToggleUnpaid,
                ),
                const SizedBox(width: IdSpace.s2),
                _FilterPill(
                  pillKey: const ValueKey<String>('orders-filter-overdue'),
                  label: overdueLabel,
                  selected: filter.overdue != null,
                  icon: Icons.keyboard_arrow_down,
                  onTap: onOpenOverdue,
                ),
                const SizedBox(width: IdSpace.s2),
                _FilterPill(
                  pillKey: const ValueKey<String>('orders-filter-status'),
                  label: statusLabel,
                  selected: filter.singleStatus != null,
                  icon: Icons.keyboard_arrow_down,
                  onTap: onOpenStatus,
                ),
                const SizedBox(width: IdSpace.s2),
                _FilterPill(
                  pillKey: const ValueKey<String>('orders-filter-dates'),
                  label: dateChipLabel,
                  selected: filter.hasDateFilter,
                  icon: Icons.event_outlined,
                  onTap: onOpenDates,
                ),
                if (filter.isFiltered) ...[
                  const SizedBox(width: IdSpace.s2),
                  TextButton(
                    key: const ValueKey<String>('orders-clear-filters'),
                    onPressed: onClearAll,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: IdSpace.s3,
                      ),
                    ),
                    child: Text(l10n.ordersClearFiltersButton),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.pillKey,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final Key pillKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.primarySoft : c.surface,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? c.primary : c.borderStrong),
        ),
        child: InkWell(
          key: pillKey,
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: IdSpace.s3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: t.labelSm.copyWith(
                      color: selected ? c.onPrimarySoft : c.text,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                  if (icon != null) ...[
                    const SizedBox(width: IdSpace.s1),
                    Icon(
                      icon,
                      size: IdSize.iconSm,
                      color: selected ? c.onPrimarySoft : c.textMuted,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrdersListView extends StatelessWidget {
  const _OrdersListView({
    required this.state,
    required this.onRefresh,
    required this.onLoadMore,
    required this.onOpenOrder,
  });

  final OrdersListState state;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final ValueChanged<String> onOpenOrder;

  @override
  Widget build(BuildContext context) {
    final showFooter =
        state.hasMore || state.isLoadingMore || state.loadMoreError != null;
    final itemCount = state.items.length + (showFooter ? 1 : 0);

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is ScrollUpdateNotification &&
              state.hasMore &&
              !state.isLoadingMore &&
              state.loadMoreError == null &&
              notification.metrics.extentAfter < 240) {
            onLoadMore();
          }
          return false;
        },
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            IdSpace.s4,
            IdSpace.s3,
            IdSpace.s4,
            IdSpace.s6,
          ),
          itemCount: itemCount,
          separatorBuilder: (_, _) => const SizedBox(height: IdSpace.s2),
          itemBuilder: (context, index) {
            if (index >= state.items.length) {
              return _OrdersPagingFooter(
                state: state,
                onLoadMore: onLoadMore,
              );
            }
            final order = state.items[index];
            return _OrderListRow(
              order: order,
              onTap: () => onOpenOrder(order.id),
            );
          },
        ),
      ),
    );
  }
}

class _OrderListRow extends StatelessWidget {
  const _OrderListRow({required this.order, required this.onTap});

  final OrderDto order;
  final VoidCallback onTap;

  static bool _isPickupPhase(OrderDto order) {
    return order.status == OrderStatus.pending ||
        order.status == OrderStatus.pickupAssigned ||
        (order.status == OrderStatus.cancelled && order.pickedUpAt == null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    final rawName = order.customer?.name?.trim();
    final rawPhone = order.customer?.phone?.trim();
    final customerLabel = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : (rawPhone != null && rawPhone.isNotEmpty)
        ? formatPhone(rawPhone, l10n)
        : l10n.commonUnnamedCustomer;

    final pickupPhase = _isPickupPhase(order);
    final area = addressAreaLabel(
      pickupPhase ? order.pickupAddress : order.deliveryAddress,
    );
    final schedule = pickupPhase
        ? l10n.ordersRowPickupSchedule(
            formatCalendarDate(order.pickupDate),
            order.pickupSlotLabel,
          )
        : l10n.ordersRowDeliverySchedule(
            formatCalendarDate(order.deliveryDate),
            order.deliverySlotLabel,
          );

    final showDue =
        order.amountDuePaise > 0 &&
        order.status != OrderStatus.cancelled &&
        order.duesWaivedAt == null;

    return IdCard(
      key: ValueKey<String>('orders-row-${order.id}'),
      onTap: onTap,
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: IdSpace.s2,
                  runSpacing: IdSpace.s1,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(order.orderNumber, style: t.orderId),
                    if (order.isExpress) const ExpressBadge(),
                  ],
                ),
              ),
              const SizedBox(width: IdSpace.s2),
              OrderStatusChip(status: order.status),
            ],
          ),
          const SizedBox(height: IdSpace.s2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(child: Text(customerLabel, style: t.title)),
              const SizedBox(width: IdSpace.s2),
              Text(
                formatRupees(order.totalPaise),
                style: t.title.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: IdSpace.s1),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$area · $schedule',
                  style: t.caption.copyWith(color: c.textMuted),
                ),
              ),
              if (showDue) ...[
                const SizedBox(width: IdSpace.s2),
                StatusChip(
                  label: l10n.ordersRowAmountDue(
                    formatRupees(order.amountDuePaise),
                  ),
                  tone: order.dueState == DueState.dueAfterDelivery
                      ? StatusTone.danger
                      : StatusTone.warning,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _OrdersPagingFooter extends StatelessWidget {
  const _OrdersPagingFooter({required this.state, required this.onLoadMore});

  final OrdersListState state;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    if (state.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: IdSpace.s4),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }

    if (state.loadMoreError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: IdSpace.s3),
        child: Column(
          children: [
            Text(
              state.loadMoreError!.userMessage(l10n),
              style: t.caption.copyWith(color: c.danger),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: IdSpace.s2),
            OutlinedButton.icon(
              key: const ValueKey<String>('orders-load-more-retry'),
              onPressed: onLoadMore,
              icon: const Icon(Icons.refresh, size: IdSize.iconMd),
              label: Text(l10n.commonRetry),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: IdSpace.s2),
      child: OutlinedButton(
        key: const ValueKey<String>('orders-load-more'),
        onPressed: onLoadMore,
        child: Text(l10n.ordersLoadMoreButton),
      ),
    );
  }
}

class _OrdersLoadingSkeleton extends StatelessWidget {
  const _OrdersLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;

    Widget bar({required double height, double? width}) {
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: c.surfaceSoft,
          borderRadius: BorderRadius.circular(IdRadius.md),
        ),
      );
    }

    return Semantics(
      key: const ValueKey<String>('orders-loading-skeleton'),
      label: l10n.commonLoading,
      child: ExcludeSemantics(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(IdSpace.s4),
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(height: IdSpace.s2),
              IdCard(
                padding: const EdgeInsets.all(IdSpace.s4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        bar(height: 20, width: 100),
                        const Spacer(),
                        bar(height: 24, width: 110),
                      ],
                    ),
                    const SizedBox(height: IdSpace.s2),
                    bar(height: 20, width: 180),
                    const SizedBox(height: IdSpace.s2),
                    bar(height: 14, width: 220),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
