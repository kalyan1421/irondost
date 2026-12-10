import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/router.dart';
import '../../core/format.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/empty_state.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../customers/customer_detail_screen.dart';
import '../order_detail/order_detail_screen.dart';
import 'insights_models.dart';
import 'insights_providers.dart';

/// Insights screen (`/more/insights`): date presets, customer/order/revenue/funnel/on-time/rating/locality cards,
/// and paged lapsed customers. Never renders partner leaderboards or per-partner rows.
class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  static const List<int> _presetDays = <int>[7, 30, 90, 180];

  InsightsDateRange? _customRange;
  String? _rangeError;
  Days _lapsedDays = Days.value30;

  InsightsDateRange _activeRange(String todayIso) {
    return _customRange ?? presetInsightsRange(todayIso, 30);
  }

  void _selectPreset(String todayIso, int days) {
    setState(() {
      _customRange = presetInsightsRange(todayIso, days);
      _rangeError = null;
    });
  }

  Future<void> _pickCustomDate({
    required bool isFrom,
    required InsightsDateRange current,
    required String todayIso,
  }) async {
    final initial =
        parseIsoCalendarDateUtcNoon(isFrom ? current.from : current.to) ??
        DateTime.utc(2026, 12, 10, 12);
    final last =
        parseIsoCalendarDateUtcNoon(todayIso) ?? DateTime.utc(2026, 12, 10, 12);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(last) ? last : initial,
      firstDate: DateTime.utc(2024, 1, 1),
      lastDate: last,
    );
    if (picked == null || !mounted) return;
    final iso = formatUtcDateIso(picked);
    final nextFrom = isFrom ? iso : current.from;
    final nextTo = isFrom ? current.to : iso;
    final error = validateInsightsDateRange(nextFrom, nextTo, context.l10n);
    setState(() {
      if (error == null) {
        _customRange = InsightsDateRange(from: nextFrom, to: nextTo);
        _rangeError = null;
      } else {
        _rangeError = error;
      }
    });
  }

  void _openCustomer(String customerId) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      unawaited(router.push(AdminRoutes.customerDetail(customerId)));
    } else {
      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CustomerDetailScreen(customerId: customerId),
          ),
        ),
      );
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

  Future<void> _refreshAll(InsightsDateRange activeRange) async {
    await Future.wait<void>(<Future<void>>[
      ref.read(insightsReportProvider(activeRange).notifier).refresh(),
      ref.read(lapsedCustomersProvider(_lapsedDays).notifier).refresh(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final todayIso = istToday(ref.watch(istClockProvider)());
    final activeRange = _activeRange(todayIso);
    final asyncInsights = ref.watch(insightsReportProvider(activeRange));
    final asyncLapsed = ref.watch(lapsedCustomersProvider(_lapsedDays));

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(l10n.moreInsights),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: IdSpace.s2),
            child: IconButton(
              key: const ValueKey<String>('insights-refresh-button'),
              tooltip: l10n.commonRefresh,
              onPressed: () => unawaited(_refreshAll(activeRange)),
              icon: const Icon(Icons.refresh),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _refreshAll(activeRange),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            IdSpace.s4,
            IdSpace.s3,
            IdSpace.s4,
            IdSpace.s8,
          ),
          children: [
            Text(
              l10n.insightsSubtitle,
              style: t.caption.copyWith(color: c.textMuted),
            ),
            const SizedBox(height: IdSpace.s3),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < _presetDays.length; i++) ...[
                    if (i > 0) const SizedBox(width: IdSpace.s2),
                    ChoiceChip(
                      key: ValueKey<String>(
                        'insights-preset-${_presetDays[i]}',
                      ),
                      label: Text(
                        l10n.insightsPresetLastDays('${_presetDays[i]}'),
                      ),
                      selected:
                          activeRange ==
                          presetInsightsRange(todayIso, _presetDays[i]),
                      onSelected: (_) =>
                          _selectPreset(todayIso, _presetDays[i]),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: IdSpace.s3),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey<String>('insights-date-from'),
                    onPressed: () => unawaited(
                      _pickCustomDate(
                        isFrom: true,
                        current: activeRange,
                        todayIso: todayIso,
                      ),
                    ),
                    icon: const Icon(
                      Icons.calendar_today_outlined,
                      size: IdSize.iconSm,
                    ),
                    label: Text(formatCalendarDate(activeRange.from)),
                  ),
                ),
                const SizedBox(width: IdSpace.s2),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey<String>('insights-date-to'),
                    onPressed: () => unawaited(
                      _pickCustomDate(
                        isFrom: false,
                        current: activeRange,
                        todayIso: todayIso,
                      ),
                    ),
                    icon: const Icon(Icons.event_outlined, size: IdSize.iconSm),
                    label: Text(formatCalendarDate(activeRange.to)),
                  ),
                ),
              ],
            ),
            if (_rangeError != null) ...[
              const SizedBox(height: IdSpace.s2),
              Text(
                _rangeError!,
                style: t.caption.copyWith(color: c.danger),
              ),
            ],
            const SizedBox(height: IdSpace.s4),
            switch (asyncInsights) {
              AsyncData<InsightsDto>(:final value) => _InsightsReportSections(
                data: value,
                onOpenOrder: _openOrder,
              ),
              AsyncError<InsightsDto>(:final error) => ErrorState(
                body: ApiFailure.from(error).userMessage(l10n),
                onRetry: () => unawaited(
                  ref.read(insightsReportProvider(activeRange).notifier).retry(),
                ),
              ),
              _ => Semantics(
                key: const ValueKey<String>('insights-loading'),
                label: l10n.commonLoading,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: IdSpace.s8),
                  child: Center(
                    child: Text(
                      l10n.commonLoading,
                      style: t.body.copyWith(color: c.textMuted),
                    ),
                  ),
                ),
              ),
            },
            const SizedBox(height: IdSpace.s4),
            _LapsedCustomersSection(
              selectedDays: _lapsedDays,
              asyncLapsed: asyncLapsed,
              onSelectDays: (next) => setState(() => _lapsedDays = next),
              onOpenCustomer: _openCustomer,
              onRetry: () => unawaited(
                ref.read(lapsedCustomersProvider(_lapsedDays).notifier).retry(),
              ),
              onLoadMore: () => unawaited(
                ref
                    .read(lapsedCustomersProvider(_lapsedDays).notifier)
                    .loadNextPage(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InsightsReportSections extends StatelessWidget {
  const _InsightsReportSections({
    required this.data,
    required this.onOpenOrder,
  });

  final InsightsDto data;
  final ValueChanged<String> onOpenOrder;

  Color _rateColor(num? rate, IdColors c) {
    if (rate == null) return c.text;
    if (rate < 0.6) return c.danger;
    if (rate < 0.8) return c.warning;
    return c.text;
  }

  String _onTimeSub(OnTimeRateDto r, AppLocalizations l10n) {
    final total = r.total.toInt();
    if (total == 0) return l10n.insightsNoLegs;
    return l10n.insightsOnTimeCountOfTotal('${r.onTime.toInt()}', '$total');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final cust = data.customers;
    final ratings = data.ratings;

    var totalOrders = 0;
    var totalRevenuePaise = 0;
    for (final loc in data.localities) {
      totalOrders += loc.orders.toInt();
      totalRevenuePaise += loc.revenuePaise.toInt();
    }

    final ratingCount = ratings.count.toInt();
    final ratingCountText = ratingCount == 0
        ? l10n.insightsNoRatingsYet
        : (ratingCount == 1
              ? l10n.insightsRatingCountSingular('1')
              : l10n.insightsRatingCountPlural('$ratingCount'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.insightsGeneratedStatus(
            formatCalendarDate(data.from),
            formatCalendarDate(data.to),
            formatIstDateTime(data.generatedAt),
          ),
          style: t.caption.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: IdSpace.s3),
        Row(
          children: [
            Expanded(
              child: _StatTileCard(
                label: l10n.insightsOrdersInRangeLabel,
                value: '$totalOrders',
              ),
            ),
            const SizedBox(width: IdSpace.s3),
            Expanded(
              child: _StatTileCard(
                label: l10n.insightsRevenueInRangeLabel,
                value: formatRupees(totalRevenuePaise),
              ),
            ),
          ],
        ),
        const SizedBox(height: IdSpace.s3),
        Row(
          children: [
            Expanded(
              child: _StatTileCard(
                label: l10n.insightsNewCustomersLabel,
                value: '${cust.newCustomers.toInt()}',
                subtitle: l10n.insightsNewCustomersSub,
              ),
            ),
            const SizedBox(width: IdSpace.s3),
            Expanded(
              child: _StatTileCard(
                label: l10n.insightsActiveCustomersLabel,
                value: '${cust.activeCustomers.toInt()}',
                subtitle: l10n.insightsActiveCustomersSub(
                  '${cust.repeatCustomers.toInt()}',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: IdSpace.s3),
        Row(
          children: [
            Expanded(
              child: _StatTileCard(
                label: l10n.insightsRepeatRateLabel,
                value: formatInsightsPercent(cust.repeatRate),
                subtitle: cust.medianDaysBetweenOrders != null
                    ? l10n.insightsMedianDaysSub(
                        '${cust.medianDaysBetweenOrders!.round()}',
                      )
                    : l10n.insightsTooFewRepeatSub,
              ),
            ),
            const SizedBox(width: IdSpace.s3),
            Expanded(
              child: _StatTileCard(
                label: l10n.insightsAverageRatingLabel,
                value: ratings.averageStars == null
                    ? '–'
                    : '${ratings.averageStars!.toStringAsFixed(1)} ★',
                subtitle: ratingCountText,
              ),
            ),
          ],
        ),
        const SizedBox(height: IdSpace.s3),
        _OnTimeCard(
          onTime: data.onTime,
          pickupSub: _onTimeSub(data.onTime.pickup, l10n),
          deliverySub: _onTimeSub(data.onTime.delivery, l10n),
          pickupColor: _rateColor(data.onTime.pickup.rate, c),
          deliveryColor: _rateColor(data.onTime.delivery.rate, c),
        ),
        const SizedBox(height: IdSpace.s3),
        _FunnelCard(funnel: data.funnel),
        const SizedBox(height: IdSpace.s3),
        _RatingsDistributionCard(ratings: ratings),
        const SizedBox(height: IdSpace.s3),
        _LowRatingsCard(low: ratings.low, onOpenOrder: onOpenOrder),
        const SizedBox(height: IdSpace.s3),
        _LocalitiesCard(localities: data.localities),
        const SizedBox(height: IdSpace.s4),
        Text(l10n.insightsLapsedHeading, style: t.title),
        const SizedBox(height: IdSpace.s2),
        Row(
          children: [
            Expanded(
              child: _StatTileCard(
                label: l10n.insightsLapsedBand30,
                value: '${cust.lapsed.days30.toInt()}',
                subtitle: l10n.insightsLapsedSinceLastOrder,
              ),
            ),
            const SizedBox(width: IdSpace.s2),
            Expanded(
              child: _StatTileCard(
                label: l10n.insightsLapsedBand60,
                value: '${cust.lapsed.days60.toInt()}',
                subtitle: l10n.insightsLapsedSinceLastOrder,
              ),
            ),
            const SizedBox(width: IdSpace.s2),
            Expanded(
              child: _StatTileCard(
                label: l10n.insightsLapsedBand90,
                value: '${cust.lapsed.days90.toInt()}',
                subtitle: l10n.insightsLapsedSinceLastOrder,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatTileCard extends StatelessWidget {
  const _StatTileCard({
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
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.labelSm.copyWith(color: c.textMuted)),
          const SizedBox(height: IdSpace.s1),
          Text(
            value,
            style: t.titleLg.copyWith(color: c.text),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: IdSpace.s1),
            Text(
              subtitle!,
              style: t.caption.copyWith(color: c.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _OnTimeCard extends StatelessWidget {
  const _OnTimeCard({
    required this.onTime,
    required this.pickupSub,
    required this.deliverySub,
    required this.pickupColor,
    required this.deliveryColor,
  });

  final OnTimeInsightsDto onTime;
  final String pickupSub;
  final String deliverySub;
  final Color pickupColor;
  final Color deliveryColor;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.insightsOnTimeTitle, style: t.title),
          const SizedBox(height: IdSpace.s1),
          Text(
            l10n.insightsOnTimeSubtitle,
            style: t.caption.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: IdSpace.s3),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.insightsPickupsOnTimeLabel,
                      style: t.labelSm.copyWith(color: c.textMuted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatInsightsPercent(onTime.pickup.rate),
                      style: t.titleLg.copyWith(color: pickupColor),
                    ),
                    Text(
                      pickupSub,
                      style: t.caption.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: IdSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.insightsDeliveriesOnTimeLabel,
                      style: t.labelSm.copyWith(color: c.textMuted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatInsightsPercent(onTime.delivery.rate),
                      style: t.titleLg.copyWith(color: deliveryColor),
                    ),
                    Text(
                      deliverySub,
                      style: t.caption.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FunnelCard extends StatelessWidget {
  const _FunnelCard({required this.funnel});

  final FunnelInsightsDto funnel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final signedUp = funnel.signedUp.toInt();
    final steps = <(String label, int count)>[
      (l10n.insightsFunnelSignedUp, signedUp),
      (l10n.insightsFunnelSavedAddress, funnel.savedAddress.toInt()),
      (l10n.insightsFunnelPlacedOrder, funnel.placedOrder.toInt()),
      (l10n.insightsFunnelDelivered, funnel.delivered.toInt()),
      (l10n.insightsFunnelSecondOrder, funnel.secondOrder.toInt()),
    ];
    final top = signedUp > 1 ? signedUp : 1;

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.insightsFunnelTitle, style: t.title),
          const SizedBox(height: IdSpace.s1),
          Text(
            l10n.insightsFunnelSubtitle,
            style: t.caption.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: IdSpace.s3),
          if (signedUp == 0)
            Text(
              l10n.insightsFunnelEmpty,
              style: t.body.copyWith(color: c.textMuted),
            )
          else
            for (var i = 0; i < steps.length; i++) ...[
              if (i > 0) const SizedBox(height: IdSpace.s3),
              Builder(
                builder: (context) {
                  final prev = i == 0 ? null : steps[i - 1].$2;
                  final current = steps[i].$2;
                  final prevRate = prev == null
                      ? null
                      : (prev > 0
                            ? formatInsightsPercent(current / prev)
                            : '–');
                  final widthFactor = (current / top).clamp(0.0, 1.0);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(steps[i].$1, style: t.body)),
                          Text('$current', style: t.label),
                          if (prevRate != null) ...[
                            const SizedBox(width: IdSpace.s2),
                            Text(
                              l10n.insightsFunnelOfPrevious(prevRate),
                              style: t.caption.copyWith(color: c.textMuted),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: IdSpace.s1),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(IdRadius.full),
                        child: Container(
                          height: 8,
                          color: c.surfaceSoft,
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: widthFactor,
                            child: Container(height: 8, color: c.primary),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
        ],
      ),
    );
  }
}

class _RatingsDistributionCard extends StatelessWidget {
  const _RatingsDistributionCard({required this.ratings});

  final RatingInsightsDto ratings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final count = ratings.count.toInt();

    var maxDist = 1;
    for (final n in ratings.distribution) {
      if (n.toInt() > maxDist) maxDist = n.toInt();
    }

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.insightsRatingsTitle, style: t.title),
          const SizedBox(height: IdSpace.s1),
          Text(
            l10n.insightsRatingsSubtitle,
            style: t.caption.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: IdSpace.s3),
          if (count == 0)
            Text(
              l10n.insightsRatingsEmpty,
              style: t.body.copyWith(color: c.textMuted),
            )
          else ...[
            Row(
              children: [
                Text(
                  ratings.averageStars == null
                      ? '–'
                      : '${ratings.averageStars!.toStringAsFixed(1)} ★',
                  style: t.headline,
                ),
                const SizedBox(width: IdSpace.s3),
                Text(
                  count == 1
                      ? l10n.insightsRatingCountSingular('1')
                      : l10n.insightsRatingCountPlural('$count'),
                  style: t.caption.copyWith(color: c.textMuted),
                ),
              ],
            ),
            const SizedBox(height: IdSpace.s3),
            for (final star in const <int>[5, 4, 3, 2, 1]) ...[
              if (star < 5) const SizedBox(height: IdSpace.s2),
              Builder(
                builder: (context) {
                  final starCount = star - 1 < ratings.distribution.length
                      ? ratings.distribution[star - 1].toInt()
                      : 0;
                  final factor = (starCount / maxDist).clamp(0.0, 1.0);
                  return Row(
                    children: [
                      SizedBox(
                        width: 36,
                        child: Text(
                          '$star ★',
                          style: t.caption.copyWith(color: c.textMuted),
                        ),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(IdRadius.full),
                          child: Container(
                            height: 8,
                            color: c.surfaceSoft,
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: factor,
                              child: Container(
                                height: 8,
                                color: star <= 3 ? c.warning : c.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 32,
                        child: Text(
                          '$starCount',
                          textAlign: TextAlign.end,
                          style: t.caption,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _LowRatingsCard extends StatelessWidget {
  const _LowRatingsCard({required this.low, required this.onOpenOrder});

  final List<LowRatingDto> low;
  final ValueChanged<String> onOpenOrder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.insightsLowRatingsTitle, style: t.title),
          const SizedBox(height: IdSpace.s1),
          Text(
            l10n.insightsLowRatingsSubtitle,
            style: t.caption.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: IdSpace.s3),
          if (low.isEmpty)
            Text(
              l10n.insightsLowRatingsEmptyBody,
              style: t.body.copyWith(color: c.textMuted),
            )
          else
            for (var i = 0; i < low.length; i++) ...[
              if (i > 0) const Divider(height: IdSpace.s4),
              InkWell(
                key: ValueKey<String>('insights-low-rating-${low[i].orderId}'),
                borderRadius: BorderRadius.circular(IdRadius.md),
                onTap: () => onOpenOrder(low[i].orderId),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: IdSize.touchTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: IdSpace.s1),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '${low[i].stars.toInt()} ★',
                              style: t.label.copyWith(color: c.warning),
                            ),
                            const SizedBox(width: IdSpace.s2),
                            Text(
                              low[i].orderNumber,
                              style: t.orderId.copyWith(color: c.primary),
                            ),
                            const SizedBox(width: IdSpace.s2),
                            Expanded(
                              child: Text(
                                formatIstDateTime(low[i].createdAt),
                                textAlign: TextAlign.end,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.caption.copyWith(color: c.textMuted),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          low[i].comment != null &&
                                  low[i].comment!.trim().isNotEmpty
                              ? '${low[i].customerName?.trim().isNotEmpty == true ? low[i].customerName!.trim() : l10n.commonUnnamedCustomer}: ${low[i].comment!.trim()}'
                              : '${low[i].customerName?.trim().isNotEmpty == true ? low[i].customerName!.trim() : l10n.commonUnnamedCustomer} ${l10n.insightsLowRatingNoComment}',
                          style: t.body,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
        ],
      ),
    );
  }
}

class _LocalitiesCard extends StatelessWidget {
  const _LocalitiesCard({required this.localities});

  final List<LocalityInsightDto> localities;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.insightsLocalitiesTitle, style: t.title),
          const SizedBox(height: IdSpace.s1),
          Text(
            l10n.insightsLocalitiesSubtitle,
            style: t.caption.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: IdSpace.s3),
          if (localities.isEmpty)
            Text(
              l10n.insightsLocalitiesEmpty,
              style: t.body.copyWith(color: c.textMuted),
            )
          else
            for (var i = 0; i < localities.length; i++) ...[
              if (i > 0) const Divider(height: IdSpace.s4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          localities[i].area?.trim().isNotEmpty == true
                              ? localities[i].area!.trim()
                              : l10n.insightsLocalityUnnamed,
                          style: t.title,
                        ),
                        Text(
                          localities[i].pincode,
                          style: t.caption.copyWith(color: c.textMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: IdSpace.s2),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatRupees(localities[i].revenuePaise),
                        style: t.label,
                      ),
                      Text(
                        '${localities[i].orders.toInt() == 1 ? l10n.paymentMixOrdersCountSingular('1') : l10n.paymentMixOrdersCountPlural('${localities[i].orders.toInt()}')} · ${l10n.insightsLocalityAverageBasket(formatRupees(localities[i].averageBasketPaise))}',
                        style: t.caption.copyWith(color: c.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
            ],
        ],
      ),
    );
  }
}

class _LapsedCustomersSection extends StatelessWidget {
  const _LapsedCustomersSection({
    required this.selectedDays,
    required this.asyncLapsed,
    required this.onSelectDays,
    required this.onOpenCustomer,
    required this.onRetry,
    required this.onLoadMore,
  });

  final Days selectedDays;
  final AsyncValue<LapsedCustomersState> asyncLapsed;
  final ValueChanged<Days> onSelectDays;
  final ValueChanged<String> onOpenCustomer;
  final VoidCallback onRetry;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final tabs = <(Days days, String keySuffix, String label)>[
      (Days.value30, '30', l10n.insightsLapsedTab30),
      (Days.value60, '60', l10n.insightsLapsedTab60),
      (Days.value90, '90', l10n.insightsLapsedTab90),
    ];

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.insightsLapsedCardTitle, style: t.title),
          const SizedBox(height: IdSpace.s1),
          Text(
            l10n.insightsLapsedCardSubtitle,
            style: t.caption.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: IdSpace.s3),
          Wrap(
            spacing: IdSpace.s2,
            runSpacing: IdSpace.s2,
            children: [
              for (final tab in tabs)
                ChoiceChip(
                  key: ValueKey<String>('insights-lapsed-days-${tab.$2}'),
                  label: Text(tab.$3),
                  selected: selectedDays == tab.$1,
                  onSelected: (_) => onSelectDays(tab.$1),
                ),
            ],
          ),
          const SizedBox(height: IdSpace.s3),
          switch (asyncLapsed) {
            AsyncData<LapsedCustomersState>(:final value) =>
              value.items.isEmpty
                  ? EmptyState(
                      icon: Icons.people_outline,
                      title: l10n.insightsLapsedEmptyTitle,
                      body: l10n.insightsLapsedEmptyBody(
                        '${selectedDays.json ?? 30}',
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < value.items.length; i++) ...[
                          if (i > 0) const Divider(height: IdSpace.s4),
                          _LapsedCustomerRow(
                            customer: value.items[i],
                            onTap: () => onOpenCustomer(value.items[i].id),
                          ),
                        ],
                        if (value.loadMoreError != null || value.hasMore) ...[
                          const SizedBox(height: IdSpace.s3),
                          if (value.isLoadingMore)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(IdSpace.s2),
                                child: SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            )
                          else if (value.loadMoreError != null)
                            Column(
                              children: [
                                Text(
                                  value.loadMoreError!.userMessage(l10n),
                                  style: t.caption.copyWith(color: c.danger),
                                ),
                                const SizedBox(height: IdSpace.s2),
                                OutlinedButton.icon(
                                  onPressed: onLoadMore,
                                  icon: const Icon(
                                    Icons.refresh,
                                    size: IdSize.iconSm,
                                  ),
                                  label: Text(l10n.commonRetry),
                                ),
                              ],
                            )
                          else
                            Center(
                              child: OutlinedButton(
                                key: const ValueKey<String>(
                                  'insights-lapsed-load-more',
                                ),
                                onPressed: onLoadMore,
                                child: Text(l10n.insightsLapsedLoadMore),
                              ),
                            ),
                        ],
                      ],
                    ),
            AsyncError<LapsedCustomersState>(:final error) => ErrorState(
              body: ApiFailure.from(error).userMessage(l10n),
              onRetry: onRetry,
            ),
            _ => Padding(
              padding: const EdgeInsets.symmetric(vertical: IdSpace.s4),
              child: Center(
                child: Text(
                  l10n.commonLoading,
                  style: t.body.copyWith(color: c.textMuted),
                ),
              ),
            ),
          },
        ],
      ),
    );
  }
}

class _LapsedCustomerRow extends StatelessWidget {
  const _LapsedCustomerRow({required this.customer, required this.onTap});

  final LapsedCustomerDto customer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final rawName = customer.name?.trim();
    final displayName = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : l10n.commonUnnamedCustomer;
    final telUri = buildTelUri(customer.phone);
    final orderCount = customer.orderCount.toInt();
    final ordersLabel = orderCount == 1
        ? l10n.paymentMixOrdersCountSingular('1')
        : l10n.paymentMixOrdersCountPlural('$orderCount');

    return InkWell(
      key: ValueKey<String>('insights-lapsed-row-${customer.id}'),
      borderRadius: BorderRadius.circular(IdRadius.md),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: IdSpace.s2),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: t.title.copyWith(color: c.primary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      customer.lastOrderPincode != null &&
                              customer.lastOrderPincode!.trim().isNotEmpty
                          ? '${formatPhone(customer.phone, l10n)} · ${customer.lastOrderPincode}'
                          : formatPhone(customer.phone, l10n),
                      style: t.caption.copyWith(color: c.textMuted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$ordersLabel · ${l10n.customersLastOrderOn(formatIstDate(customer.lastOrderAt))} (${customer.lastOrderNumber})',
                      style: t.caption.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ),
              if (telUri != null)
                IconButton(
                  tooltip: l10n.commonCallTooltip(displayName),
                  onPressed: () => unawaited(launchUrl(telUri)),
                  icon: const Icon(Icons.phone_outlined, size: IdSize.iconMd),
                ),
              Icon(
                Icons.chevron_right,
                size: IdSize.iconMd,
                color: c.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
