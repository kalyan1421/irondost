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
import '../../design/widgets/status_chip.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../customers/customer_detail_screen.dart';
import 'outside_area_providers.dart';
import 'outside_area_repository.dart';

const List<DistanceBand> _orderedBands = <DistanceBand>[
  DistanceBand.under6,
  DistanceBand.km68,
  DistanceBand.km810,
  DistanceBand.km10Plus,
  DistanceBand.unknown,
];

(String label, String hint) _bandMeta(DistanceBand band, AppLocalizations l10n) {
  return switch (band) {
    DistanceBand.under6 => (
      l10n.outsideAreaBandUnder6Label,
      l10n.outsideAreaBandUnder6Hint,
    ),
    DistanceBand.km68 => (
      l10n.outsideAreaBand6To8Label,
      l10n.outsideAreaBand6To8Hint,
    ),
    DistanceBand.km810 => (
      l10n.outsideAreaBand8To10Label,
      l10n.outsideAreaBand8To10Hint,
    ),
    DistanceBand.km10Plus => (
      l10n.outsideAreaBand10PlusLabel,
      l10n.outsideAreaBand10PlusHint,
    ),
    DistanceBand.unknown || DistanceBand.$unknown => (
      l10n.outsideAreaBandUnknownLabel,
      l10n.outsideAreaBandUnknownHint,
    ),
  };
}

/// Outside-area requests screen (`/more/outside-area`): grouped demand by distance band and PIN/locality,
/// plus paged customer requests and confirmed "Mark as told".
class OutsideAreaScreen extends ConsumerStatefulWidget {
  const OutsideAreaScreen({super.key});

  @override
  ConsumerState<OutsideAreaScreen> createState() => _OutsideAreaScreenState();
}

class _OutsideAreaScreenState extends ConsumerState<OutsideAreaScreen> {
  AreaInterestStatus _status = AreaInterestStatus.open;
  final Set<String> _busyIds = <String>{};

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

  Future<void> _confirmAndMarkTold(AreaInterestItemDto item) async {
    if (_busyIds.contains(item.id)) return;
    final l10n = context.l10n;
    final trimmedName = item.customerName?.trim();
    final who = (trimmedName != null && trimmedName.isNotEmpty)
        ? trimmedName
        : l10n.outsideAreaThisCustomer;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.outsideAreaConfirmToldTitle),
        content: Text(l10n.outsideAreaConfirmToldBody(who, item.locality)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('outside-area-told-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.outsideAreaMarkToldButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyIds.add(item.id));
    try {
      await ref.read(outsideAreaRepositoryProvider).markTold(item.id);
      if (!mounted) return;
      ref.invalidate(outsideAreaProvider);
      await ref.read(outsideAreaProvider(_status).notifier).refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.outsideAreaMarkedToldSnack(who))),
        );
    } on Object catch (error) {
      if (!mounted) return;
      unawaited(ref.read(outsideAreaProvider(_status).notifier).refresh());
      final msg = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(item.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final asyncData = ref.watch(outsideAreaProvider(_status));

    final statusFilters = <(String key, AreaInterestStatus status, String label)>[
      ('OPEN', AreaInterestStatus.open, l10n.outsideAreaStatusOpen),
      ('TOLD', AreaInterestStatus.told, l10n.outsideAreaStatusTold),
      ('ALL', AreaInterestStatus.all, l10n.outsideAreaStatusAll),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(l10n.moreOutsideArea),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: IdSpace.s2),
            child: IconButton(
              key: const ValueKey<String>('outside-area-refresh-button'),
              tooltip: l10n.commonRefresh,
              onPressed: () => unawaited(
                ref.read(outsideAreaProvider(_status).notifier).refresh(),
              ),
              icon: const Icon(Icons.refresh),
            ),
          ),
        ],
      ),
      body: switch (asyncData) {
        AsyncData<OutsideAreaState>(:final value) => RefreshIndicator(
          onRefresh: () =>
              ref.read(outsideAreaProvider(_status).notifier).refresh(),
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
                l10n.outsideAreaSubtitle,
                style: t.caption.copyWith(color: c.textMuted),
              ),
              const SizedBox(height: IdSpace.s4),
              Text(
                value.openTotal == 1
                    ? l10n.outsideAreaWaitingSingular('1')
                    : l10n.outsideAreaWaitingPlural('${value.openTotal}'),
                style: t.title,
              ),
              const SizedBox(height: IdSpace.s2),
              for (var i = 0; i < _orderedBands.length; i++) ...[
                if (i > 0) const SizedBox(height: IdSpace.s2),
                _DistanceBandRow(
                  band: _orderedBands[i],
                  count: value.countForBand(_orderedBands[i]),
                ),
              ],
              const SizedBox(height: IdSpace.s5),
              Text(l10n.outsideAreaByPinHeading, style: t.title),
              const SizedBox(height: IdSpace.s2),
              if (value.areas.isEmpty)
                EmptyState(
                  icon: Icons.location_off_outlined,
                  title: l10n.outsideAreaEmptyWaitingTitle,
                  body: l10n.outsideAreaEmptyWaitingBody,
                )
              else
                IdListGroup(
                  children: [
                    for (final area in value.areas) _AreaGroupTile(area: area),
                  ],
                ),
              const SizedBox(height: IdSpace.s5),
              Text(l10n.outsideAreaRequestsHeading, style: t.title),
              const SizedBox(height: IdSpace.s2),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < statusFilters.length; i++) ...[
                      if (i > 0) const SizedBox(width: IdSpace.s2),
                      ChoiceChip(
                        key: ValueKey<String>(
                          'outside-area-status-${statusFilters[i].$1}',
                        ),
                        label: Text(statusFilters[i].$3),
                        selected: _status == statusFilters[i].$2,
                        onSelected: (_) =>
                            setState(() => _status = statusFilters[i].$2),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: IdSpace.s3),
              if (value.items.isEmpty)
                _status == AreaInterestStatus.open
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: IdSpace.s3,
                        ),
                        child: Text(
                          l10n.outsideAreaNoOpenRequests,
                          style: t.body.copyWith(color: c.textMuted),
                        ),
                      )
                    : EmptyState(
                        icon: Icons.location_off_outlined,
                        title: _status == AreaInterestStatus.told
                            ? l10n.outsideAreaEmptyToldTitle
                            : l10n.outsideAreaEmptyAllTitle,
                        body: _status == AreaInterestStatus.told
                            ? l10n.outsideAreaEmptyToldBody
                            : l10n.outsideAreaEmptyAllBody,
                      )
              else ...[
                for (var i = 0; i < value.items.length; i++) ...[
                  if (i > 0) const SizedBox(height: IdSpace.s2),
                  _AreaRequestCard(
                    item: value.items[i],
                    isBusy: _busyIds.contains(value.items[i].id),
                    onOpenCustomer: () =>
                        _openCustomer(value.items[i].customerId),
                    onMarkTold: () =>
                        unawaited(_confirmAndMarkTold(value.items[i])),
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
                          child: CircularProgressIndicator(strokeWidth: 2),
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
                          onPressed: () => unawaited(
                            ref
                                .read(outsideAreaProvider(_status).notifier)
                                .loadNextPage(),
                          ),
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
                        key: const ValueKey<String>('outside-area-load-more'),
                        onPressed: () => unawaited(
                          ref
                              .read(outsideAreaProvider(_status).notifier)
                              .loadNextPage(),
                        ),
                        child: Text(l10n.outsideAreaLoadMore),
                      ),
                    ),
                ],
              ],
            ],
          ),
        ),
        AsyncError<OutsideAreaState>(:final error) => ErrorState(
          body: ApiFailure.from(error).userMessage(l10n),
          onRetry: () => unawaited(
            ref.read(outsideAreaProvider(_status).notifier).retry(),
          ),
        ),
        _ => Semantics(
          key: const ValueKey<String>('outside-area-loading'),
          label: l10n.commonLoading,
          child: Center(
            child: Text(
              l10n.commonLoading,
              style: t.body.copyWith(color: c.textMuted),
            ),
          ),
        ),
      },
    );
  }
}

class _DistanceBandRow extends StatelessWidget {
  const _DistanceBandRow({required this.band, required this.count});

  final DistanceBand band;
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final (label, hint) = _bandMeta(band, context.l10n);
    return IdCard(
      padding: const EdgeInsets.symmetric(
        horizontal: IdSpace.s4,
        vertical: IdSpace.s3,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: t.title),
                const SizedBox(height: 2),
                Text(hint, style: t.caption.copyWith(color: c.textMuted)),
              ],
            ),
          ),
          const SizedBox(width: IdSpace.s3),
          Text(
            '$count',
            style: t.titleLg.copyWith(
              color: count > 0 ? c.text : c.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _AreaGroupTile extends StatelessWidget {
  const _AreaGroupTile({required this.area});

  final AreaInterestGroupDto area;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final (bandLabel, _) = _bandMeta(area.band, l10n);
    final distanceLine = area.nearestKm != null
        ? '$bandLabel · ${l10n.outsideAreaNearestKm('${area.nearestKm}')}'
        : bandLabel;

    return Padding(
      key: ValueKey<String>(
        'outside-area-group-${area.pincode}-${area.locality}-${area.band.json}',
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: IdSpace.s4,
        vertical: IdSpace.s3,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(area.locality, style: t.title),
                const SizedBox(height: 2),
                Text(
                  '${l10n.outsideAreaPinLine(area.pincode)} · $distanceLine',
                  style: t.caption.copyWith(color: c.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: IdSpace.s3),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusChip(
                label: l10n.outsideAreaGroupWaitingCount(
                  '${area.count.toInt()}',
                ),
                tone: StatusTone.info,
              ),
              const SizedBox(height: IdSpace.s1),
              Text(
                formatIstDate(area.newestAt),
                style: t.caption.copyWith(color: c.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AreaRequestCard extends StatelessWidget {
  const _AreaRequestCard({
    required this.item,
    required this.isBusy,
    required this.onOpenCustomer,
    required this.onMarkTold,
  });

  final AreaInterestItemDto item;
  final bool isBusy;
  final VoidCallback onOpenCustomer;
  final VoidCallback onMarkTold;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final trimmedName = item.customerName?.trim();
    final displayName = (trimmedName != null && trimmedName.isNotEmpty)
        ? trimmedName
        : l10n.commonNoName;
    final isOpen = item.notifiedAt == null;
    final (bandLabel, _) = _bandMeta(item.band, l10n);
    final distanceText = item.distanceKm != null
        ? l10n.outsideAreaDistanceKm('${item.distanceKm}')
        : '–';
    final telUri = buildTelUri(item.customerPhone);

    return IdCard(
      key: ValueKey<String>('outside-area-item-${item.id}'),
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(IdRadius.sm),
                  onTap: onOpenCustomer,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: IdSize.touchTarget,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: t.title.copyWith(color: c.primary),
                          ),
                          Text(
                            formatPhone(item.customerPhone, l10n),
                            style: t.caption.copyWith(color: c.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (telUri != null)
                IconButton(
                  tooltip: l10n.commonCallTooltip(displayName),
                  onPressed: () => unawaited(launchUrl(telUri)),
                  icon: const Icon(Icons.phone_outlined, size: IdSize.iconMd),
                ),
              StatusChip(
                label: isOpen
                    ? l10n.outsideAreaStatusOpen
                    : l10n.outsideAreaStatusTold,
                tone: isOpen ? StatusTone.warning : StatusTone.success,
              ),
            ],
          ),
          const SizedBox(height: IdSpace.s2),
          Text(
            '${item.locality} · ${l10n.outsideAreaPinLine(item.pincode)}',
            style: t.body,
          ),
          const SizedBox(height: 2),
          Text(
            '$distanceText · $bandLabel',
            style: t.caption.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: 2),
          Text(
            item.notifiedAt != null
                ? '${l10n.outsideAreaAskedAt(formatIstDateTime(item.createdAt))} · ${l10n.outsideAreaToldAt(formatIstDateTime(item.notifiedAt!))}'
                : l10n.outsideAreaAskedAt(formatIstDateTime(item.createdAt)),
            style: t.caption.copyWith(color: c.textMuted),
          ),
          if (isOpen) ...[
            const SizedBox(height: IdSpace.s3),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: IdSpace.s2,
                runSpacing: IdSpace.s2,
                children: [
                  OutlinedButton.icon(
                    key: ValueKey<String>('outside-area-told-${item.id}'),
                    onPressed: isBusy ? null : onMarkTold,
                    icon: const Icon(Icons.done_all, size: IdSize.iconSm),
                    label: Text(l10n.outsideAreaMarkToldButton),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
