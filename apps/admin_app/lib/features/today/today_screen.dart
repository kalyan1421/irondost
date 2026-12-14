import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/external_launcher.dart';
import '../../core/format.dart';
import '../../core/order_status_ui.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/empty_state.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/section_header.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../order_detail/next_step_action.dart';
import 'today_providers.dart';
import 'today_repository.dart';

/// Today board (`/today`): Next up stop, Needs attention strip, and Pickups / Workshop / Deliveries sections.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final asyncBoard = ref.watch(todayBoardProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabToday)),
      body: switch (asyncBoard) {
        AsyncData<TodayBoardData>(:final value) =>
          value.isCompletelyEmpty
              ? RefreshIndicator(
                  onRefresh: () =>
                      ref.read(todayBoardProvider.notifier).refresh(),
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverFillRemaining(
                        hasScrollBody: true,
                        child: EmptyState(
                          icon: Icons.today_outlined,
                          title: l10n.todayEmptyTitle,
                          body: l10n.todayEmptyBody,
                        ),
                      ),
                    ],
                  ),
                )
              : _TodayBoardBody(data: value),
        AsyncError<TodayBoardData>(:final error) => ErrorState(
          body: ApiFailure.from(error).userMessage(l10n),
          onRetry: () =>
              unawaited(ref.read(todayBoardProvider.notifier).retry()),
        ),
        _ => const _TodayLoadingSkeleton(),
      },
    );
  }
}

class _TodayBoardBody extends ConsumerWidget {
  const _TodayBoardBody({required this.data});

  final TodayBoardData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    return RefreshIndicator(
      onRefresh: () => ref.read(todayBoardProvider.notifier).refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          IdSpace.s4,
          IdSpace.s2,
          IdSpace.s4,
          IdSpace.s6,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.only(
              left: IdSpace.s1,
              bottom: IdSpace.s3,
            ),
            child: Text(
              formatCalendarDate(data.today),
              style: t.labelSm.copyWith(color: c.textMuted),
            ),
          ),
          if (data.nextUp != null) ...[
            _NextUpCard(stop: data.nextUp!),
            const SizedBox(height: IdSpace.s2),
          ],
          _NeedsAttentionStrip(dashboard: data.dashboard),
          if (!data.hasOrders)
            Padding(
              padding: const EdgeInsets.only(top: IdSpace.s4),
              child: EmptyState(
                icon: Icons.today_outlined,
                title: l10n.todayEmptyTitle,
                body: l10n.todayEmptyBody,
              ),
            )
          else ...[
            _TodaySection(
              sectionSlug: 'pickups',
              title: l10n.todaySectionPickups,
              count: data.pickupsCount,
              orders: data.pickups,
              slotOf: (o) => o.pickupSlotLabel,
              areaOf: (o) => addressAreaLabel(o.pickupAddress),
            ),
            _TodaySection(
              sectionSlug: 'workshop',
              title: l10n.todaySectionWorkshop,
              count: data.workshopCount,
              orders: data.workshop,
              slotOf: (o) => o.deliveryDate == data.today
                  ? o.deliverySlotLabel
                  : '${formatCalendarDate(o.deliveryDate)} · ${o.deliverySlotLabel}',
              areaOf: (o) => addressAreaLabel(o.deliveryAddress),
            ),
            _TodaySection(
              sectionSlug: 'deliveries',
              title: l10n.todaySectionDeliveries,
              count: data.deliveriesCount,
              orders: data.deliveries,
              slotOf: (o) => o.deliverySlotLabel,
              areaOf: (o) => addressAreaLabel(o.deliveryAddress),
            ),
          ],
        ],
      ),
    );
  }
}

class _NextUpCard extends ConsumerStatefulWidget {
  const _NextUpCard({required this.stop});

  final TodayNextStop stop;

  @override
  ConsumerState<_NextUpCard> createState() => _NextUpCardState();
}

class _NextUpCardState extends ConsumerState<_NextUpCard> {
  bool _submitting = false;

  Future<void> _handleNextStep(OrderNextStepSpec step) async {
    if (_submitting) return;
    final order = widget.stop.order;
    final flowKind = step.flowKind;
    if (flowKind != null) {
      final updated = await openOrderStepFlow(
        context,
        flowKind: flowKind,
        orderId: order.id,
        initialOrder: order,
      );
      if (updated != null && mounted) {
        await ref.read(todayBoardProvider.notifier).refresh();
      }
      return;
    }
    final target = step.targetStatus;
    if (target == null) return;

    final confirmed = await confirmSimpleNextStep(
      context,
      orderNumber: order.orderNumber,
      step: step,
    );
    if (!confirmed || !mounted) return;

    setState(() => _submitting = true);
    try {
      await ref
          .read(todayRepositoryProvider)
          .changeStatus(orderId: order.id, status: target);
      await ref.read(todayBoardProvider.notifier).refresh();
    } on Object catch (error) {
      if (!mounted) return;
      final message = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final order = widget.stop.order;
    final customerName = order.customer?.name?.trim();
    final displayCustomer = (customerName != null && customerName.isNotEmpty)
        ? customerName
        : l10n.commonUnnamedCustomer;
    final nextStep = nextStepForOrderStatus(order.status);
    final tel = buildTelUri(order.customer?.phone);
    final mapsUri = buildDirectionsUri(widget.stop.address);

    return IdCard(
      key: const ValueKey<String>('today-next-up-card'),
      onTap: () => unawaited(context.push(AdminRoutes.orderDetail(order.id))),
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: IdSpace.s3,
                  vertical: IdSpace.s1,
                ),
                decoration: BoxDecoration(
                  color: c.primarySoft,
                  borderRadius: BorderRadius.circular(IdRadius.full),
                ),
                child: Text(
                  '${l10n.todayNextUpTitle} · ${widget.stop.isPickup ? l10n.todayLegPickup : l10n.todayLegDelivery}',
                  style: t.labelSm.copyWith(color: c.onPrimarySoft),
                ),
              ),
              const SizedBox(width: IdSpace.s2),
              if (order.isExpress) ...[
                const ExpressBadge(),
                const SizedBox(width: IdSpace.s2),
              ],
              const Spacer(),
              Text(
                order.orderNumber,
                style: t.orderId.copyWith(color: c.textMuted),
              ),
            ],
          ),
          const SizedBox(height: IdSpace.s3),
          Text(displayCustomer, style: t.titleLg),
          const SizedBox(height: IdSpace.s1),
          Wrap(
            spacing: IdSpace.s3,
            runSpacing: IdSpace.s1,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.place_outlined,
                    size: IdSize.iconSm,
                    color: c.textMuted,
                  ),
                  const SizedBox(width: IdSpace.s1),
                  Flexible(
                    child: Text(
                      widget.stop.area,
                      style: t.body.copyWith(color: c.textMuted),
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.schedule_outlined,
                    size: IdSize.iconSm,
                    color: c.textMuted,
                  ),
                  const SizedBox(width: IdSpace.s1),
                  Text(
                    widget.stop.slotLabel,
                    style: t.body.copyWith(
                      color: c.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: IdSpace.s3),
          Row(
            children: [
              if (tel != null) ...[
                IconButton.outlined(
                  tooltip: l10n.orderCallButton,
                  onPressed: () =>
                      unawaited(ref.read(externalUriLauncherProvider)(tel)),
                  icon: const Icon(Icons.phone_outlined, size: IdSize.iconMd),
                ),
                const SizedBox(width: IdSpace.s2),
              ],
              IconButton.outlined(
                tooltip: l10n.orderDirectionsButton,
                onPressed: () =>
                    unawaited(ref.read(externalUriLauncherProvider)(mapsUri)),
                icon: const Icon(
                  Icons.directions_outlined,
                  size: IdSize.iconMd,
                ),
              ),
              if (nextStep != null) ...[
                const SizedBox(width: IdSpace.s2),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey<String>('today-next-up-action'),
                    onPressed: _submitting
                        ? null
                        : () => unawaited(_handleNextStep(nextStep)),
                    child: _submitting
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: c.onPrimary,
                            ),
                          )
                        : Text(nextStep.buttonLabel(l10n)),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _NeedsAttentionStrip extends StatelessWidget {
  const _NeedsAttentionStrip({required this.dashboard});

  final DashboardDto dashboard;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = <({String key, String label, int count, String query})>[
      (
        key: 'open-issues',
        label: l10n.todayAttentionOpenIssues,
        count: dashboard.openIssues.toInt(),
        query: 'openIssues=1',
      ),
      (
        key: 'price-approval',
        label: l10n.todayAttentionPriceApproval,
        count: dashboard.pendingAdjustments.toInt(),
        query: 'approvalPending=1',
      ),
      (
        key: 'refunds-due',
        label: l10n.todayAttentionRefundsDue,
        count: dashboard.refundsDue.toInt(),
        query: 'refundDue=1',
      ),
      (
        key: 'undelivered-alerts',
        label: l10n.todayAttentionUndeliveredAlerts,
        count: dashboard.undeliveredAlerts.toInt(),
        query: 'undeliveredAlerts=1',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.todayNeedsAttentionTitle),
        LayoutBuilder(
          builder: (context, constraints) {
            final singleColumn =
                constraints.maxWidth < 300 ||
                MediaQuery.textScalerOf(context).scale(1) > 1.3;
            if (singleColumn) {
              return Column(
                children: [
                  for (final (i, item) in items.indexed) ...[
                    if (i > 0) const SizedBox(height: IdSpace.s2),
                    _AttentionTile(
                      tileKey: ValueKey<String>('today-attention-${item.key}'),
                      label: item.label,
                      count: item.count,
                      onTap: () =>
                          context.go('${AdminRoutes.orders}?${item.query}'),
                    ),
                  ],
                ],
              );
            }
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _AttentionTile(
                        tileKey: ValueKey<String>(
                          'today-attention-${items[0].key}',
                        ),
                        label: items[0].label,
                        count: items[0].count,
                        onTap: () => context.go(
                          '${AdminRoutes.orders}?${items[0].query}',
                        ),
                      ),
                    ),
                    const SizedBox(width: IdSpace.s2),
                    Expanded(
                      child: _AttentionTile(
                        tileKey: ValueKey<String>(
                          'today-attention-${items[1].key}',
                        ),
                        label: items[1].label,
                        count: items[1].count,
                        onTap: () => context.go(
                          '${AdminRoutes.orders}?${items[1].query}',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: IdSpace.s2),
                Row(
                  children: [
                    Expanded(
                      child: _AttentionTile(
                        tileKey: ValueKey<String>(
                          'today-attention-${items[2].key}',
                        ),
                        label: items[2].label,
                        count: items[2].count,
                        onTap: () => context.go(
                          '${AdminRoutes.orders}?${items[2].query}',
                        ),
                      ),
                    ),
                    const SizedBox(width: IdSpace.s2),
                    Expanded(
                      child: _AttentionTile(
                        tileKey: ValueKey<String>(
                          'today-attention-${items[3].key}',
                        ),
                        label: items[3].label,
                        count: items[3].count,
                        onTap: () => context.go(
                          '${AdminRoutes.orders}?${items[3].query}',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _AttentionTile extends StatelessWidget {
  const _AttentionTile({
    required this.tileKey,
    required this.label,
    required this.count,
    required this.onTap,
  });

  final Key tileKey;
  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final highlighted = count > 0;

    return IdCard(
      key: tileKey,
      onTap: onTap,
      padding: const EdgeInsets.all(IdSpace.s3),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$count',
              style: t.titleLg.copyWith(
                color: highlighted ? c.warning : c.textMuted,
              ),
            ),
            const SizedBox(height: IdSpace.s1),
            Text(
              label,
              style: t.caption.copyWith(
                color: highlighted ? c.text : c.textMuted,
                fontWeight: highlighted ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodaySection extends StatelessWidget {
  const _TodaySection({
    required this.sectionSlug,
    required this.title,
    required this.count,
    required this.orders,
    required this.slotOf,
    required this.areaOf,
  });

  final String sectionSlug;
  final String title;
  final int count;
  final List<OrderDto> orders;
  final String Function(OrderDto order) slotOf;
  final String Function(OrderDto order) areaOf;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: title,
          trailing: Container(
            key: ValueKey<String>('today-section-$sectionSlug-count-$count'),
            padding: const EdgeInsets.symmetric(
              horizontal: IdSpace.s2,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: c.surfaceSoft,
              borderRadius: BorderRadius.circular(IdRadius.full),
            ),
            child: Text(
              '$count',
              style: t.labelSm.copyWith(color: c.textMuted),
            ),
          ),
        ),
        if (orders.isEmpty)
          IdCard(
            padding: const EdgeInsets.symmetric(
              horizontal: IdSpace.s4,
              vertical: IdSpace.s3,
            ),
            child: Text(
              l10n.todaySectionEmpty,
              style: t.body.copyWith(color: c.textMuted),
            ),
          )
        else
          IdListGroup(
            children: [
              for (final order in orders)
                _TodayOrderRow(
                  order: order,
                  area: areaOf(order),
                  slot: slotOf(order),
                ),
            ],
          ),
      ],
    );
  }
}

class _TodayOrderRow extends StatelessWidget {
  const _TodayOrderRow({
    required this.order,
    required this.area,
    required this.slot,
  });

  final OrderDto order;
  final String area;
  final String slot;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final l10n = context.l10n;
    final rawCustomer = order.customer?.name?.trim();
    final customerName = (rawCustomer != null && rawCustomer.isNotEmpty)
        ? rawCustomer
        : l10n.commonUnnamedCustomer;

    return Semantics(
      button: true,
      child: InkWell(
        key: ValueKey<String>('today-order-row-${order.id}'),
        onTap: () => unawaited(context.push(AdminRoutes.orderDetail(order.id))),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: IdSpace.s4,
            vertical: IdSpace.s3,
          ),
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
              const SizedBox(height: IdSpace.s1),
              Text(customerName, style: t.title),
              const SizedBox(height: 2),
              Text(
                '$area · $slot',
                style: t.caption.copyWith(color: c.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayLoadingSkeleton extends StatelessWidget {
  const _TodayLoadingSkeleton();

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
      key: const ValueKey<String>('today-loading-skeleton'),
      label: l10n.commonLoading,
      child: ExcludeSemantics(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(IdSpace.s4),
          children: [
            IdCard(
              padding: const EdgeInsets.all(IdSpace.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bar(height: 24, width: 120),
                  const SizedBox(height: IdSpace.s3),
                  bar(height: 22, width: 200),
                  const SizedBox(height: IdSpace.s2),
                  bar(height: 16, width: 160),
                  const SizedBox(height: IdSpace.s3),
                  bar(height: IdSize.buttonHeight),
                ],
              ),
            ),
            const SizedBox(height: IdSpace.s4),
            Row(
              children: [
                Expanded(child: bar(height: 68)),
                const SizedBox(width: IdSpace.s2),
                Expanded(child: bar(height: 68)),
              ],
            ),
            const SizedBox(height: IdSpace.s4),
            bar(height: 18, width: 130),
            const SizedBox(height: IdSpace.s2),
            bar(height: 88),
            const SizedBox(height: IdSpace.s2),
            bar(height: 88),
          ],
        ),
      ),
    );
  }
}
