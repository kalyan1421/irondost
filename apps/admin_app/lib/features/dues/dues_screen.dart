import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/format.dart';
import '../../core/phone.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/empty_state.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/status_chip.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../order_detail/order_detail_screen.dart';
import '../payments/payment_mix_screen.dart';
import 'dues_models.dart';
import 'dues_providers.dart';

/// Dues screen (`/more/dues`): summary tiles, search & filters, customer-linked rows, and order links.
class DuesScreen extends ConsumerStatefulWidget {
  const DuesScreen({super.key});

  @override
  ConsumerState<DuesScreen> createState() => _DuesScreenState();
}

class _DuesScreenState extends ConsumerState<DuesScreen> {
  DuesFilter _filter = const DuesFilter();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String raw) {
    _searchDebounce?.cancel();
    setState(() {});
    final delay = ref.read(duesSearchDebounceProvider);
    _searchDebounce = Timer(delay, () {
      if (!mounted) return;
      final next = _filter.withCustomer(raw);
      if (next != _filter) {
        setState(() => _filter = next);
      }
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _filter = _filter.withCustomer(''));
  }

  void _clearAllFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _filter = const DuesFilter());
  }

  Future<void> _openOverduePicker() async {
    final picked = await _showMinDaysOverdueSheet(
      context,
      current: _filter.minDaysOverdue,
    );
    if (picked == null || !mounted) return;
    _searchDebounce?.cancel();
    setState(() {
      _filter = _filter
          .withCustomer(_searchController.text)
          .withMinDaysOverdue(picked());
    });
  }

  void _toggleIncludeWaived() {
    _searchDebounce?.cancel();
    setState(() {
      _filter = _filter
          .withCustomer(_searchController.text)
          .toggleIncludeWaived();
    });
  }

  Future<void> _refreshAll() async {
    ref.invalidate(duesSummaryProvider);
    await ref.read(duesListProvider(_filter).notifier).refresh();
  }

  void _openCustomer(String customerId) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      unawaited(router.push(AdminRoutes.customerDetail(customerId)));
    }
  }

  void _openOrder(String orderId) {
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

  void _openPaymentMix() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      unawaited(router.push(AdminRoutes.paymentsMix));
    } else {
      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const PaymentMixScreen()),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final asyncSummary = ref.watch(duesSummaryProvider);
    final asyncList = ref.watch(duesListProvider(_filter));

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(l10n.moreDues),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: IdSpace.s2),
            child: TextButton.icon(
              key: const ValueKey<String>('dues-open-mix-button'),
              onPressed: _openPaymentMix,
              icon: const Icon(
                Icons.pie_chart_outline_rounded,
                size: IdSize.iconSm,
              ),
              label: Text(l10n.paymentsMixButton),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Material(
            color: c.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    IdSpace.s4,
                    IdSpace.s2,
                    IdSpace.s4,
                    IdSpace.s2,
                  ),
                  child: TextField(
                    key: const ValueKey<String>('dues-search-input'),
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: l10n.duesSearchHint,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              key: const ValueKey<String>('dues-search-clear'),
                              tooltip: l10n.ordersSearchClearTooltip,
                              onPressed: _clearSearch,
                              icon: const Icon(Icons.close),
                            ),
                    ),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(
                    IdSpace.s4,
                    0,
                    IdSpace.s4,
                    IdSpace.s3,
                  ),
                  child: Row(
                    children: [
                      _DuesFilterPill(
                        pillKey: const ValueKey<String>('dues-filter-min-days'),
                        label: _filter.minDaysOverdue == null
                            ? l10n.duesFilterOverdueAny
                            : l10n.duesFilterOverdueAtLeast(
                                '${_filter.minDaysOverdue}',
                              ),
                        selected: _filter.minDaysOverdue != null,
                        showDropdownArrow: true,
                        onTap: () => unawaited(_openOverduePicker()),
                      ),
                      const SizedBox(width: IdSpace.s2),
                      _DuesFilterPill(
                        pillKey: const ValueKey<String>(
                          'dues-filter-include-waived',
                        ),
                        label: l10n.duesFilterIncludeWaived,
                        selected: _filter.includeWaived,
                        onTap: _toggleIncludeWaived,
                      ),
                      if (_filter.isFiltered) ...[
                        const SizedBox(width: IdSpace.s2),
                        _DuesFilterPill(
                          pillKey: const ValueKey<String>('dues-clear-filters'),
                          label: l10n.ordersClearFiltersButton,
                          selected: false,
                          onTap: _clearAllFilters,
                        ),
                      ],
                    ],
                  ),
                ),
                Divider(height: 1, thickness: 1, color: c.border),
              ],
            ),
          ),
          Expanded(
            child: switch (asyncList) {
              AsyncData<DuesListState>(:final value) => _DuesContentView(
                summaryAsync: asyncSummary,
                state: value,
                filter: _filter,
                onRefresh: _refreshAll,
                onClearFilters: _clearAllFilters,
                onOpenCustomer: _openCustomer,
                onOpenOrder: _openOrder,
                onLoadMore: () => unawaited(
                  ref.read(duesListProvider(_filter).notifier).loadNextPage(),
                ),
              ),
              AsyncError<DuesListState>(:final error) => ErrorState(
                body: ApiFailure.from(error).userMessage(l10n),
                onRetry: () {
                  ref.invalidate(duesSummaryProvider);
                  unawaited(
                    ref.read(duesListProvider(_filter).notifier).retry(),
                  );
                },
              ),
              _ => Semantics(
                key: const ValueKey<String>('dues-loading'),
                label: l10n.commonLoading,
                child: Center(
                  child: Text(
                    l10n.commonLoading,
                    style: t.body.copyWith(color: c.textMuted),
                  ),
                ),
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _DuesContentView extends StatelessWidget {
  const _DuesContentView({
    required this.summaryAsync,
    required this.state,
    required this.filter,
    required this.onRefresh,
    required this.onClearFilters,
    required this.onOpenCustomer,
    required this.onOpenOrder,
    required this.onLoadMore,
  });

  final AsyncValue<DuesSummaryDto> summaryAsync;
  final DuesListState state;
  final DuesFilter filter;
  final Future<void> Function() onRefresh;
  final VoidCallback onClearFilters;
  final ValueChanged<String> onOpenCustomer;
  final ValueChanged<String> onOpenOrder;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          IdSpace.s4,
          IdSpace.s3,
          IdSpace.s4,
          IdSpace.s8,
        ),
        children: [
          if (summaryAsync.hasValue) ...[
            _DuesSummaryRow(summary: summaryAsync.requireValue),
            const SizedBox(height: IdSpace.s3),
          ],
          if (filter.isFiltered && state.items.isNotEmpty) ...[
            Text(
              l10n.duesViewSummary(
                '${state.total}',
                formatRupees(state.totalDuePaise),
              ),
              style: t.caption.copyWith(color: c.textMuted),
            ),
            const SizedBox(height: IdSpace.s2),
          ],
          if (state.items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: IdSpace.s6),
              child: EmptyState(
                icon: Icons.account_balance_wallet_outlined,
                title: filter.isFiltered
                    ? l10n.duesEmptyFilteredTitle
                    : l10n.duesEmptyTitle,
                body: filter.isFiltered
                    ? l10n.duesEmptyFilteredBody
                    : l10n.duesEmptyBody,
                action: filter.isFiltered
                    ? OutlinedButton(
                        onPressed: onClearFilters,
                        child: Text(l10n.ordersClearFiltersButton),
                      )
                    : null,
              ),
            )
          else ...[
            for (var i = 0; i < state.items.length; i++) ...[
              if (i > 0) const SizedBox(height: IdSpace.s2),
              _DueItemCard(
                item: state.items[i],
                onTapCustomer: () =>
                    onOpenCustomer(state.items[i].customer.id),
                onTapOrder: () => onOpenOrder(state.items[i].orderId),
              ),
            ],
            if (state.loadMoreError != null || state.hasMore) ...[
              const SizedBox(height: IdSpace.s3),
              _DuesLoadMoreFooter(
                isLoadingMore: state.isLoadingMore,
                loadMoreError: state.loadMoreError,
                onLoadMore: onLoadMore,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _DuesSummaryRow extends StatelessWidget {
  const _DuesSummaryRow({required this.summary});

  final DuesSummaryDto summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IdCard(
          padding: const EdgeInsets.all(IdSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.duesTotalDueLabel,
                style: context.text.caption.copyWith(
                  color: context.colors.textMuted,
                ),
              ),
              const SizedBox(height: IdSpace.s1),
              Text(
                formatRupees(summary.totalDuePaise),
                style: context.text.titleLg.copyWith(
                  color: summary.totalDuePaise > 0
                      ? context.colors.danger
                      : context.colors.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                l10n.duesTotalDueSub,
                style: context.text.caption.copyWith(
                  color: context.colors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: IdSpace.s2),
        Row(
          children: [
            Expanded(
              child: _SmallSummaryTile(
                label: l10n.duesOrdersCountLabel,
                value: '${summary.count.toInt()}',
              ),
            ),
            const SizedBox(width: IdSpace.s2),
            Expanded(
              child: _SmallSummaryTile(
                label: l10n.duesOldestLabel,
                value: formatDuesDays(summary.oldestDays.toInt(), l10n),
                subtitle: l10n.duesOldestSub,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SmallSummaryTile extends StatelessWidget {
  const _SmallSummaryTile({
    required this.label,
    required this.value,
    this.subtitle,
  });

  final String label;
  final String value;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.caption.copyWith(color: c.textMuted)),
          const SizedBox(height: IdSpace.s1),
          Text(value, style: t.title),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle!, style: t.caption.copyWith(color: c.textMuted)),
          ],
        ],
      ),
    );
  }
}

class _DueItemCard extends StatelessWidget {
  const _DueItemCard({
    required this.item,
    required this.onTapCustomer,
    required this.onTapOrder,
  });

  final AdminDueDto item;
  final VoidCallback onTapCustomer;
  final VoidCallback onTapOrder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    final customerName = item.customer.name?.trim();
    final hasName = customerName != null && customerName.isNotEmpty;
    final customerPhone = item.customer.phone?.trim();
    final hasPhone = customerPhone != null && customerPhone.isNotEmpty;

    final daysText = formatDuesDays(item.daysOverdue.toInt(), l10n);
    final deliveredText = l10n.duesDeliveredLine(
      formatIstDate(item.deliveredAt),
      daysText,
    );
    final remindersText = l10n.duesRemindersLine(
      item.remindedAt24 != null
          ? l10n.duesReminderSent
          : l10n.duesReminderNotYet,
      item.remindedAt72 != null
          ? l10n.duesReminderSent
          : l10n.duesReminderNotYet,
    );

    return IdCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: ValueKey<String>('dues-row-${item.orderId}'),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(IdRadius.card),
            ),
            onTap: onTapCustomer,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                IdSpace.s4,
                IdSpace.s3,
                IdSpace.s4,
                IdSpace.s3,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hasName ? customerName : l10n.customerNotGiven,
                              style: t.title,
                            ),
                            if (hasPhone) ...[
                              const SizedBox(height: 2),
                              Text(
                                IndianPhone.display(customerPhone),
                                style: t.body.copyWith(color: c.textMuted),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: IdSpace.s2),
                      Text(
                        formatRupees(item.duePaise),
                        style: t.title.copyWith(
                          color: item.waived ? c.textMuted : c.danger,
                          decoration: item.waived
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ],
                  ),
                  if (item.pendingUpi || item.waived) ...[
                    const SizedBox(height: IdSpace.s2),
                    Wrap(
                      spacing: IdSpace.s2,
                      runSpacing: IdSpace.s1,
                      children: [
                        if (item.pendingUpi)
                          StatusChip(
                            label: l10n.duesUpiWaitingBadge,
                            tone: StatusTone.warning,
                          ),
                        if (item.waived)
                          StatusChip(
                            label: l10n.duesWaivedBadge,
                            tone: StatusTone.neutral,
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: IdSpace.s2),
                  Text(
                    deliveredText,
                    style: t.caption.copyWith(color: c.textMuted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    remindersText,
                    style: t.caption.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
          ),
          Divider(height: 1, thickness: 1, color: c.border),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: IdSpace.s2,
              vertical: 2,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: IdSize.touchTarget,
                ),
                child: TextButton.icon(
                  key: ValueKey<String>('dues-open-order-${item.orderId}'),
                  onPressed: onTapOrder,
                  icon: const Icon(
                    Icons.receipt_long_outlined,
                    size: IdSize.iconSm,
                  ),
                  label: Text(l10n.duesOpenOrderButton(item.orderNumber)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DuesFilterPill extends StatelessWidget {
  const _DuesFilterPill({
    this.pillKey,
    required this.label,
    required this.selected,
    this.showDropdownArrow = false,
    required this.onTap,
  });

  final Key? pillKey;
  final String label;
  final bool selected;
  final bool showDropdownArrow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        key: pillKey,
        color: selected ? c.primarySoft : c.surfaceSoft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(IdRadius.full),
          side: BorderSide(color: selected ? c.primary : c.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(IdRadius.full),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: IdSpace.s4,
                vertical: IdSpace.s2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: t.label.copyWith(
                      color: selected ? c.primary : c.text,
                    ),
                  ),
                  if (showDropdownArrow) ...[
                    const SizedBox(width: IdSpace.s1),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: IdSize.iconSm,
                      color: selected ? c.primary : c.textMuted,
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

class _DuesLoadMoreFooter extends StatelessWidget {
  const _DuesLoadMoreFooter({
    required this.isLoadingMore,
    required this.loadMoreError,
    required this.onLoadMore,
  });

  final bool isLoadingMore;
  final ApiFailure? loadMoreError;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    if (isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: IdSpace.s3),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (loadMoreError != null) {
      return Column(
        children: [
          Text(
            loadMoreError!.userMessage(l10n),
            textAlign: TextAlign.center,
            style: t.caption.copyWith(color: c.danger),
          ),
          const SizedBox(height: IdSpace.s2),
          OutlinedButton.icon(
            key: const ValueKey<String>('dues-load-more-retry'),
            onPressed: onLoadMore,
            icon: const Icon(Icons.refresh, size: IdSize.iconSm),
            label: Text(l10n.commonRetry),
          ),
        ],
      );
    }

    return Center(
      child: OutlinedButton(
        key: const ValueKey<String>('dues-load-more'),
        onPressed: onLoadMore,
        child: Text(l10n.duesLoadMoreButton),
      ),
    );
  }
}

Future<int? Function()?> _showMinDaysOverdueSheet(
  BuildContext context, {
  required int? current,
}) {
  const presets = <int?>[null, 1, 3, 7, 14];
  return showModalBottomSheet<int? Function()>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) {
      final l10n = sheetContext.l10n;
      return ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: IdSpace.s4),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              IdSpace.s4,
              0,
              IdSpace.s4,
              IdSpace.s2,
            ),
            child: Text(
              l10n.duesOverdueSheetTitle,
              style: sheetContext.text.titleLg,
            ),
          ),
          for (final preset in presets)
            ListTile(
              key: ValueKey<String>('dues-overdue-option-${preset ?? 'any'}'),
              minVerticalPadding: IdSpace.s3,
              title: Text(
                preset == null
                    ? l10n.duesOverdueAnyOption
                    : l10n.duesFilterOverdueAtLeast('$preset'),
              ),
              trailing: current == preset ? const Icon(Icons.check) : null,
              onTap: () => Navigator.of(sheetContext).pop(() => preset),
            ),
        ],
      );
    },
  );
}
