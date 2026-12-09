import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/format.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/empty_state.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/status_chip.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../order_detail/order_detail_screen.dart';
import 'payment_mix_screen.dart';
import 'payments_filter_sheets.dart';
import 'payments_models.dart';
import 'payments_providers.dart';

/// Payments ledger screen (`/more/payments`): filters, search, totals, entries, paging, and link to Payment mix.
class PaymentsScreen extends ConsumerStatefulWidget {
  const PaymentsScreen({super.key});

  @override
  ConsumerState<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends ConsumerState<PaymentsScreen> {
  PaymentsLedgerFilter _filter = const PaymentsLedgerFilter();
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
    final delay = ref.read(paymentsSearchDebounceProvider);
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

  void _applyFilter(PaymentsLedgerFilter next) {
    _searchDebounce?.cancel();
    setState(() => _filter = next.withSearch(_searchController.text));
  }

  void _clearAllFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _filter = const PaymentsLedgerFilter());
  }

  Future<void> _openKindPicker() async {
    final picked = await showPaymentsKindSheet(context, current: _filter.kind);
    if (picked == null || !mounted) return;
    _applyFilter(_filter.selectKind(picked()));
  }

  Future<void> _openStatusPicker() async {
    final picked = await showPaymentsStatusSheet(
      context,
      current: _filter.status,
    );
    if (picked == null || !mounted) return;
    _applyFilter(_filter.selectStatus(picked()));
  }

  Future<void> _openMethodPicker() async {
    final picked = await showPaymentsMethodSheet(
      context,
      current: _filter.method,
    );
    if (picked == null || !mounted) return;
    _applyFilter(_filter.selectMethod(picked()));
  }

  Future<void> _openDatesPicker() async {
    final today = istToday(ref.read(istClockProvider)());
    final picked = await showPaymentsDateSheet(
      context,
      initialFrom: _filter.from,
      initialTo: _filter.to,
      todayIso: today,
    );
    if (picked == null || !mounted) return;
    _applyFilter(
      _filter.setDateRange(nextFrom: picked.from, nextTo: picked.to),
    );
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
    final asyncLedger = ref.watch(paymentsLedgerProvider(_filter));

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(l10n.morePayments),
        actions: [
          TextButton.icon(
            key: const ValueKey<String>('payments-mix-button'),
            onPressed: _openPaymentMix,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: IdSpace.s3),
            ),
            icon: const Icon(Icons.pie_chart_outline, size: IdSize.iconMd),
            label: Text(l10n.paymentsMixButton),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PaymentsControlsBar(
            filter: _filter,
            searchController: _searchController,
            onSearchChanged: _onSearchChanged,
            onClearSearch: _clearSearch,
            onToggleNeedsAttention: () =>
                _applyFilter(_filter.toggleNeedsAttention()),
            onOpenKind: () => unawaited(_openKindPicker()),
            onOpenStatus: () => unawaited(_openStatusPicker()),
            onOpenMethod: () => unawaited(_openMethodPicker()),
            onOpenDates: () => unawaited(_openDatesPicker()),
            onClearAll: _clearAllFilters,
          ),
          Expanded(
            child: switch (asyncLedger) {
              AsyncData<PaymentsLedgerState>(:final value) =>
                _PaymentsLoadedView(
                  state: value,
                  filter: _filter,
                  onRefresh: () => ref
                      .read(paymentsLedgerProvider(_filter).notifier)
                      .refresh(),
                  onLoadMore: () => unawaited(
                    ref
                        .read(paymentsLedgerProvider(_filter).notifier)
                        .loadNextPage(),
                  ),
                  onOpenOrder: _openOrderDetail,
                  onClearFilters: _clearAllFilters,
                ),
              AsyncError<PaymentsLedgerState>(:final error) => ErrorState(
                body: ApiFailure.from(error).userMessage(l10n),
                onRetry: () => unawaited(
                  ref.read(paymentsLedgerProvider(_filter).notifier).retry(),
                ),
              ),
              _ => const _PaymentsLoadingSkeleton(),
            },
          ),
        ],
      ),
    );
  }
}

class _PaymentsControlsBar extends StatelessWidget {
  const _PaymentsControlsBar({
    required this.filter,
    required this.searchController,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onToggleNeedsAttention,
    required this.onOpenKind,
    required this.onOpenStatus,
    required this.onOpenMethod,
    required this.onOpenDates,
    required this.onClearAll,
  });

  final PaymentsLedgerFilter filter;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final VoidCallback onToggleNeedsAttention;
  final VoidCallback onOpenKind;
  final VoidCallback onOpenStatus;
  final VoidCallback onOpenMethod;
  final VoidCallback onOpenDates;
  final VoidCallback onClearAll;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;

    final kindLabel = filter.kind == null
        ? l10n.paymentsFilterType
        : ledgerKindFilterLabel(filter.kind!, l10n);
    final statusLabel = filter.status == null
        ? l10n.paymentsFilterStatus
        : ledgerStatusFilterLabel(filter.status!, l10n);
    final methodLabel = filter.method == null
        ? l10n.paymentsFilterMethod
        : ledgerMethodLabel(filter.method!, l10n);

    String dateLabel = l10n.paymentsFilterDates;
    if (filter.hasDateFilter) {
      final range = filter.from.isNotEmpty && filter.to.isNotEmpty
          ? '${formatCalendarDate(filter.from)} – ${formatCalendarDate(filter.to)}'
          : filter.from.isNotEmpty
          ? '≥ ${formatCalendarDate(filter.from)}'
          : '≤ ${formatCalendarDate(filter.to)}';
      dateLabel = l10n.paymentsDateRangeChip(range);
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
              key: const ValueKey<String>('payments-search-input'),
              controller: searchController,
              textInputAction: TextInputAction.search,
              onChanged: onSearchChanged,
              decoration: InputDecoration(
                hintText: l10n.paymentsSearchHint,
                prefixIcon: Icon(
                  Icons.search,
                  size: IdSize.iconMd,
                  color: c.textMuted,
                ),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        key: const ValueKey<String>('payments-search-clear'),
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
            padding: const EdgeInsets.fromLTRB(
              IdSpace.s4,
              0,
              IdSpace.s4,
              IdSpace.s2,
            ),
            child: Row(
              children: [
                _LedgerFilterPill(
                  pillKey: const ValueKey<String>('payments-filter-problem'),
                  label: l10n.paymentsFilterNeedsAttention,
                  selected: filter.isNeedsAttention,
                  icon: Icons.warning_amber_rounded,
                  onTap: onToggleNeedsAttention,
                ),
                const SizedBox(width: IdSpace.s2),
                _LedgerFilterPill(
                  pillKey: const ValueKey<String>('payments-filter-kind'),
                  label: kindLabel,
                  selected: filter.kind != null,
                  icon: Icons.keyboard_arrow_down,
                  onTap: onOpenKind,
                ),
                const SizedBox(width: IdSpace.s2),
                _LedgerFilterPill(
                  pillKey: const ValueKey<String>('payments-filter-status'),
                  label: statusLabel,
                  selected: filter.status != null && !filter.isNeedsAttention,
                  icon: Icons.keyboard_arrow_down,
                  onTap: onOpenStatus,
                ),
                const SizedBox(width: IdSpace.s2),
                _LedgerFilterPill(
                  pillKey: const ValueKey<String>('payments-filter-method'),
                  label: methodLabel,
                  selected: filter.method != null,
                  icon: Icons.keyboard_arrow_down,
                  onTap: onOpenMethod,
                ),
                const SizedBox(width: IdSpace.s2),
                _LedgerFilterPill(
                  pillKey: const ValueKey<String>('payments-filter-dates'),
                  label: dateLabel,
                  selected: filter.hasDateFilter,
                  icon: Icons.event_outlined,
                  onTap: onOpenDates,
                ),
                if (filter.isFiltered) ...[
                  const SizedBox(width: IdSpace.s2),
                  TextButton(
                    key: const ValueKey<String>('payments-clear-filters'),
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

class _LedgerFilterPill extends StatelessWidget {
  const _LedgerFilterPill({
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

class _PaymentsLoadedView extends StatelessWidget {
  const _PaymentsLoadedView({
    required this.state,
    required this.filter,
    required this.onRefresh,
    required this.onLoadMore,
    required this.onOpenOrder,
    required this.onClearFilters,
  });

  final PaymentsLedgerState state;
  final PaymentsLedgerFilter filter;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final ValueChanged<String> onOpenOrder;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final showFooter =
        state.hasMore || state.isLoadingMore || state.loadMoreError != null;

    if (state.items.isEmpty) {
      final (title, body) = filter.isNeedsAttention
          ? (l10n.paymentsEmptyAttentionTitle, l10n.paymentsEmptyAttentionBody)
          : filter.isFiltered
          ? (l10n.paymentsEmptyFilteredTitle, l10n.paymentsEmptyFilteredBody)
          : (l10n.paymentsEmptyTitle, l10n.paymentsEmptyBody);

      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(IdSpace.s4),
          children: [
            _LedgerTotalsGrid(totals: state.totals, total: state.total),
            const SizedBox(height: IdSpace.s4),
            EmptyState(
              icon: Icons.payments_outlined,
              title: title,
              body: body,
              action: filter.isFiltered
                  ? OutlinedButton(
                      onPressed: onClearFilters,
                      child: Text(l10n.ordersClearFiltersButton),
                    )
                  : null,
            ),
          ],
        ),
      );
    }

    // Index 0 = totals grid, 1..items.length = ledger entries, optional last = paging footer.
    final count = 1 + state.items.length + (showFooter ? 1 : 0);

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
          itemCount: count,
          separatorBuilder: (_, _) => const SizedBox(height: IdSpace.s2),
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: IdSpace.s1),
                child: _LedgerTotalsGrid(
                  totals: state.totals,
                  total: state.total,
                ),
              );
            }
            final entryIndex = index - 1;
            if (entryIndex >= state.items.length) {
              return _PaymentsPagingFooter(
                state: state,
                onLoadMore: onLoadMore,
              );
            }
            final entry = state.items[entryIndex];
            return _LedgerEntryCard(
              entry: entry,
              onTap: () => onOpenOrder(entry.orderId),
            );
          },
        ),
      ),
    );
  }
}

class _LedgerTotalsGrid extends StatelessWidget {
  const _LedgerTotalsGrid({required this.totals, required this.total});

  final LedgerTotalsDto totals;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    String paymentCount(num raw) {
      final n = raw.toInt();
      return n == 1
          ? l10n.paymentsCountPaymentSingular('$n')
          : l10n.paymentsCountPaymentPlural('$n');
    }

    String refundCount(num raw) {
      final n = raw.toInt();
      return n == 1
          ? l10n.paymentsCountRefundSingular('$n')
          : l10n.paymentsCountRefundPlural('$n');
    }

    String entryCount(num raw) {
      final n = raw.toInt();
      return n == 1
          ? l10n.paymentsCountEntrySingular('$n')
          : l10n.paymentsCountEntryPlural('$n');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _TotalsTile(
                label: l10n.paymentsTotalCollected,
                amount: formatRupees(totals.captured.amountPaise),
                detail: paymentCount(totals.captured.count),
              ),
            ),
            const SizedBox(width: IdSpace.s2),
            Expanded(
              child: _TotalsTile(
                label: l10n.paymentsTotalRefunded,
                amount: formatRupees(totals.refunded.amountPaise),
                detail: refundCount(totals.refunded.count),
              ),
            ),
          ],
        ),
        const SizedBox(height: IdSpace.s2),
        Row(
          children: [
            Expanded(
              child: _TotalsTile(
                label: l10n.paymentsTotalRefundPending,
                amount: formatRupees(totals.refundPending.amountPaise),
                detail: refundCount(totals.refundPending.count),
                valueColor: totals.refundPending.count > 0 ? c.warning : null,
              ),
            ),
            const SizedBox(width: IdSpace.s2),
            Expanded(
              child: _TotalsTile(
                label: l10n.paymentsTotalFailed,
                amount: formatRupees(totals.failed.amountPaise),
                detail: entryCount(totals.failed.count),
                valueColor: totals.failed.count > 0 ? c.danger : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: IdSpace.s2),
        Text(
          l10n.paymentsTotalsCaption(entryCount(total)),
          style: t.caption.copyWith(color: c.textMuted),
        ),
      ],
    );
  }
}

class _TotalsTile extends StatelessWidget {
  const _TotalsTile({
    required this.label,
    required this.amount,
    required this.detail,
    this.valueColor,
  });

  final String label;
  final String amount;
  final String detail;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.labelSm.copyWith(color: c.textMuted)),
          const SizedBox(height: IdSpace.s1),
          Text(
            amount,
            style: t.titleLg.copyWith(color: valueColor ?? c.text),
          ),
          const SizedBox(height: 2),
          Text(detail, style: t.caption.copyWith(color: c.textMuted)),
        ],
      ),
    );
  }
}

class _LedgerEntryCard extends StatelessWidget {
  const _LedgerEntryCard({required this.entry, required this.onTap});

  final LedgerEntryDto entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    final isRefund = entry.kind == LedgerKind.refund;
    final noMoneyMoved =
        entry.status == LedgerStatus.created ||
        entry.status == LedgerStatus.failed;
    final (badgeLabel, badgeTone) = ledgerEntryStatusChip(entry.status, l10n);

    final rawName = entry.customerName?.trim();
    final rawPhone = entry.customerPhone?.trim();
    final customerLabel = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : (rawPhone != null && rawPhone.isNotEmpty)
        ? formatPhone(rawPhone, l10n)
        : '—';

    final amountLabel =
        '${isRefund ? '−' : ''}${formatRupees(entry.amountPaise)}';
    final reference = entry.reference?.trim();
    final failureReason = entry.failureReason?.trim();
    final note = entry.note?.trim();

    return IdCard(
      key: ValueKey<String>('ledger-row-${entry.kind.json}-${entry.id}'),
      onTap: onTap,
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isRefund ? Icons.undo : Icons.south_west,
                size: IdSize.iconSm,
                color: c.textMuted,
              ),
              const SizedBox(width: IdSpace.s1),
              Text(
                isRefund
                    ? l10n.paymentsKindRefundRow
                    : l10n.paymentsKindPaymentRow,
                style: t.labelSm,
              ),
              const SizedBox(width: IdSpace.s2),
              Expanded(
                child: Text(
                  entry.orderNumber,
                  style: t.orderId.copyWith(color: c.textMuted),
                ),
              ),
              StatusChip(label: badgeLabel, tone: badgeTone),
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
                amountLabel,
                style: t.title.copyWith(
                  color: noMoneyMoved ? c.textMuted : c.text,
                  decoration: noMoneyMoved ? TextDecoration.lineThrough : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: IdSpace.s1),
          Text(
            '${formatIstDateTime(entry.occurredAt)} · ${ledgerMethodLabel(entry.method, l10n)}',
            style: t.caption.copyWith(color: c.textMuted),
          ),
          if (reference != null && reference.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              reference,
              style: t.orderId.copyWith(fontSize: 12, color: c.textMuted),
            ),
          ],
          if (failureReason != null && failureReason.isNotEmpty) ...[
            const SizedBox(height: IdSpace.s1),
            Text(
              failureReason,
              style: t.caption.copyWith(
                color: c.danger,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          if (note != null && note.isNotEmpty) ...[
            const SizedBox(height: IdSpace.s1),
            Text(
              note,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.caption.copyWith(color: c.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _PaymentsPagingFooter extends StatelessWidget {
  const _PaymentsPagingFooter({
    required this.state,
    required this.onLoadMore,
  });

  final PaymentsLedgerState state;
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
              key: const ValueKey<String>('payments-load-more-retry'),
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
        key: const ValueKey<String>('payments-load-more'),
        onPressed: onLoadMore,
        child: Text(l10n.paymentsLoadMoreButton),
      ),
    );
  }
}

class _PaymentsLoadingSkeleton extends StatelessWidget {
  const _PaymentsLoadingSkeleton();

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
                    bar(height: 18, width: 120),
                    const SizedBox(height: IdSpace.s2),
                    bar(height: 22, width: 180),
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
