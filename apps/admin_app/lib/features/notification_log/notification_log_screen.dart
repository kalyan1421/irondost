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
import '../order_detail/order_detail_screen.dart';
import '../today/today_providers.dart';
import 'notification_log_models.dart';
import 'notification_log_providers.dart';
import 'notification_log_repository.dart';

String _appLabel(ClientApp app, AppLocalizations l10n) {
  return switch (app) {
    ClientApp.customer => l10n.notifLogAppCustomer,
    ClientApp.admin => l10n.notifLogAppAdmin,
    ClientApp.partner || ClientApp.$unknown => l10n.notifLogAppOther,
  };
}

(String label, StatusTone tone) _statusMeta(
  PushDeliveryStatus status,
  AppLocalizations l10n,
) {
  return switch (status) {
    PushDeliveryStatus.noDevice => (
      l10n.notifLogOutcomeNoDevice,
      StatusTone.warning,
    ),
    PushDeliveryStatus.failed => (
      l10n.notifLogOutcomeFailed,
      StatusTone.danger,
    ),
    PushDeliveryStatus.partial => (
      l10n.notifLogOutcomePartial,
      StatusTone.warning,
    ),
    PushDeliveryStatus.sent || PushDeliveryStatus.$unknown => (
      l10n.notifLogStatusDeliveredBadge,
      StatusTone.success,
    ),
  };
}

/// Notification log screen (`/more/notification-log`): undelivered alerts, outcome/app/follow-up/period/order filters,
/// paging, and confirmed Retry and Mark followed up actions.
class NotificationLogScreen extends ConsumerStatefulWidget {
  const NotificationLogScreen({super.key});

  @override
  ConsumerState<NotificationLogScreen> createState() =>
      _NotificationLogScreenState();
}

class _NotificationLogScreenState extends ConsumerState<NotificationLogScreen> {
  NotificationLogFilter _filter = const NotificationLogFilter();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  final Set<String> _busyIds = <String>{};

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String raw) {
    _searchDebounce?.cancel();
    setState(() {});
    final delay = ref.read(notifLogSearchDebounceProvider);
    _searchDebounce = Timer(delay, () {
      if (!mounted) return;
      final trimmed = raw.trim();
      if (trimmed != _filter.orderNumber) {
        setState(() => _filter = _filter.copyWith(orderNumber: trimmed));
      }
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _filter = _filter.copyWith(orderNumber: ''));
  }

  void _clearAllFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _filter = const NotificationLogFilter());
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

  Future<void> _pickOutcomeFilter() async {
    final l10n = context.l10n;
    final options = <(String key, PushDeliveryStatus? value, String label)>[
      ('problems', null, l10n.notifLogOutcomeProblems),
      (
        'NO_DEVICE',
        PushDeliveryStatus.noDevice,
        l10n.notifLogOutcomeNoDevice,
      ),
      ('FAILED', PushDeliveryStatus.failed, l10n.notifLogOutcomeFailed),
      ('PARTIAL', PushDeliveryStatus.partial, l10n.notifLogOutcomePartial),
      ('SENT', PushDeliveryStatus.sent, l10n.notifLogOutcomeSent),
    ];

    final picked = await showModalBottomSheet<(bool, PushDeliveryStatus?)>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final opt in options)
                ListTile(
                  key: ValueKey<String>('notif-log-status-option-${opt.$1}'),
                  title: Text(opt.$3),
                  trailing: _filter.status == opt.$2
                      ? Icon(Icons.check, color: context.colors.primary)
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop((true, opt.$2)),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _filter = picked.$2 == null
          ? _filter.copyWith(clearStatus: true)
          : _filter.copyWith(status: picked.$2);
    });
  }

  Future<void> _pickAppFilter() async {
    final l10n = context.l10n;
    // Partner app is excluded per the no-partner/dispatch rule.
    final options = <(String key, ClientApp? value, String label)>[
      ('all', null, l10n.notifLogAppAll),
      ('CUSTOMER', ClientApp.customer, l10n.notifLogAppCustomer),
      ('ADMIN', ClientApp.admin, l10n.notifLogAppAdmin),
    ];

    final picked = await showModalBottomSheet<(bool, ClientApp?)>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final opt in options)
                ListTile(
                  key: ValueKey<String>('notif-log-app-option-${opt.$1}'),
                  title: Text(opt.$3),
                  trailing: _filter.app == opt.$2
                      ? Icon(Icons.check, color: context.colors.primary)
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop((true, opt.$2)),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _filter = picked.$2 == null
          ? _filter.copyWith(clearApp: true)
          : _filter.copyWith(app: picked.$2);
    });
  }

  Future<void> _pickFollowUpFilter() async {
    final l10n = context.l10n;
    final options = <(String key, DeliveryFollowUp value, String label)>[
      ('OPEN', DeliveryFollowUp.open, l10n.notifLogFollowUpOpen),
      ('DONE', DeliveryFollowUp.done, l10n.notifLogFollowUpDone),
      ('ALL', DeliveryFollowUp.all, l10n.notifLogFollowUpAll),
    ];

    final picked = await showModalBottomSheet<DeliveryFollowUp>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final opt in options)
                ListTile(
                  key: ValueKey<String>('notif-log-followup-option-${opt.$1}'),
                  title: Text(opt.$3),
                  trailing: _filter.followUp == opt.$2
                      ? Icon(Icons.check, color: context.colors.primary)
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop(opt.$2),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _filter = _filter.copyWith(followUp: picked));
  }

  Future<void> _pickPeriodFilter() async {
    final l10n = context.l10n;
    final options = <(String key, int? days, String label)>[
      ('14', 14, l10n.notifLogPeriod14),
      ('30', 30, l10n.notifLogPeriod30),
      ('all', null, l10n.notifLogPeriodAll),
    ];

    final picked = await showModalBottomSheet<(bool, int?)>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final opt in options)
                ListTile(
                  key: ValueKey<String>('notif-log-period-option-${opt.$1}'),
                  title: Text(opt.$3),
                  trailing: _filter.periodDays == opt.$2
                      ? Icon(Icons.check, color: context.colors.primary)
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop((true, opt.$2)),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _filter = picked.$2 == null
          ? _filter.copyWith(clearPeriodDays: true)
          : _filter.copyWith(periodDays: picked.$2);
    });
  }

  Future<void> _confirmAndRetry(DeliveryDto delivery) async {
    if (_busyIds.contains(delivery.id) || !delivery.canRetry) return;
    final l10n = context.l10n;
    final trimmedName = delivery.recipient.name?.trim();
    final who = (trimmedName != null && trimmedName.isNotEmpty)
        ? trimmedName
        : l10n.notifLogThisPerson;
    final appName = _appLabel(delivery.app, l10n).toLowerCase();
    final body = delivery.status == PushDeliveryStatus.partial
        ? l10n.notifLogRetryConfirmBodyPartial(delivery.title, who, appName)
        : l10n.notifLogRetryConfirmBody(delivery.title, who, appName);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.notifLogRetryConfirmTitle),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('notif-log-retry-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.notifLogRetryConfirmAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyIds.add(delivery.id));
    try {
      final result = await ref
          .read(notificationLogRepositoryProvider)
          .retryDelivery(delivery.id);
      if (!mounted) return;
      ref.invalidate(todayBoardProvider);
      await ref.read(notificationLogListProvider(_filter).notifier).refresh();
      if (!mounted) return;
      final currentL10n = context.l10n;
      final snackText = result.status == PushDeliveryStatus.sent
          ? currentL10n.notifLogRetryDeliveredSnack(who)
          : currentL10n.notifLogRetryStillFailedSnack(result.reason);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(snackText)));
    } on Object catch (error) {
      if (!mounted) return;
      unawaited(
        ref.read(notificationLogListProvider(_filter).notifier).refresh(),
      );
      final msg = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(delivery.id));
      }
    }
  }

  Future<void> _confirmAndMarkHandled(DeliveryDto delivery) async {
    if (_busyIds.contains(delivery.id)) return;
    final l10n = context.l10n;
    final trimmedName = delivery.recipient.name?.trim();
    final who = (trimmedName != null && trimmedName.isNotEmpty)
        ? trimmedName
        : l10n.notifLogThisPerson;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.notifLogHandledConfirmTitle),
        content: Text(l10n.notifLogHandledConfirmBody(who)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('notif-log-handled-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.notifLogHandledConfirmAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyIds.add(delivery.id));
    try {
      await ref
          .read(notificationLogRepositoryProvider)
          .markHandled(delivery.id);
      if (!mounted) return;
      ref.invalidate(todayBoardProvider);
      await ref.read(notificationLogListProvider(_filter).notifier).refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.notifLogMarkedHandledSnack)),
        );
    } on Object catch (error) {
      if (!mounted) return;
      unawaited(
        ref.read(notificationLogListProvider(_filter).notifier).refresh(),
      );
      final msg = ApiFailure.from(error).userMessage(context.l10n);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(delivery.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final asyncList = ref.watch(notificationLogListProvider(_filter));

    final statusChipLabel = switch (_filter.status) {
      null => l10n.notifLogFilterOutcome,
      PushDeliveryStatus.noDevice => l10n.notifLogOutcomeNoDevice,
      PushDeliveryStatus.failed => l10n.notifLogOutcomeFailed,
      PushDeliveryStatus.partial => l10n.notifLogOutcomePartial,
      PushDeliveryStatus.sent ||
      PushDeliveryStatus.$unknown => l10n.notifLogOutcomeSent,
    };

    final appChipLabel = switch (_filter.app) {
      null => l10n.notifLogAppAll,
      ClientApp.customer => l10n.notifLogAppCustomer,
      ClientApp.admin => l10n.notifLogAppAdmin,
      ClientApp.partner || ClientApp.$unknown => l10n.notifLogAppOther,
    };

    final followUpChipLabel = switch (_filter.followUp) {
      DeliveryFollowUp.open => l10n.notifLogFollowUpOpen,
      DeliveryFollowUp.done => l10n.notifLogFollowUpDone,
      DeliveryFollowUp.all ||
      DeliveryFollowUp.$unknown => l10n.notifLogFollowUpAll,
    };

    final periodChipLabel = switch (_filter.periodDays) {
      14 => l10n.notifLogPeriod14,
      30 => l10n.notifLogPeriod30,
      _ => l10n.notifLogPeriodAll,
    };

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(l10n.moreNotificationLog),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: IdSpace.s2),
            child: IconButton(
              key: const ValueKey<String>('notif-log-refresh-button'),
              tooltip: l10n.commonRefresh,
              onPressed: () => unawaited(
                ref
                    .read(notificationLogListProvider(_filter).notifier)
                    .refresh(),
              ),
              icon: const Icon(Icons.refresh),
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
                    key: const ValueKey<String>('notif-log-search-input'),
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: l10n.notifLogSearchHint,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              key: const ValueKey<String>(
                                'notif-log-search-clear',
                              ),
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
                      FilterChip(
                        key: const ValueKey<String>('notif-log-filter-status'),
                        label: Text(statusChipLabel),
                        selected: _filter.status != null,
                        onSelected: (_) => unawaited(_pickOutcomeFilter()),
                      ),
                      const SizedBox(width: IdSpace.s2),
                      FilterChip(
                        key: const ValueKey<String>('notif-log-filter-app'),
                        label: Text(appChipLabel),
                        selected: _filter.app != null,
                        onSelected: (_) => unawaited(_pickAppFilter()),
                      ),
                      const SizedBox(width: IdSpace.s2),
                      FilterChip(
                        key: const ValueKey<String>(
                          'notif-log-filter-followup',
                        ),
                        label: Text(followUpChipLabel),
                        selected: _filter.followUp != DeliveryFollowUp.open,
                        onSelected: (_) => unawaited(_pickFollowUpFilter()),
                      ),
                      const SizedBox(width: IdSpace.s2),
                      FilterChip(
                        key: const ValueKey<String>('notif-log-filter-period'),
                        label: Text(periodChipLabel),
                        selected: _filter.periodDays != 14,
                        onSelected: (_) => unawaited(_pickPeriodFilter()),
                      ),
                      if (_filter.isFiltered) ...[
                        const SizedBox(width: IdSpace.s2),
                        ActionChip(
                          key: const ValueKey<String>(
                            'notif-log-clear-filters',
                          ),
                          label: Text(l10n.ordersClearFiltersButton),
                          onPressed: _clearAllFilters,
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
              AsyncData<NotificationLogState>(:final value) =>
                value.items.isEmpty
                    ? RefreshIndicator(
                        onRefresh: () => ref
                            .read(notificationLogListProvider(_filter).notifier)
                            .refresh(),
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(IdSpace.s6),
                          children: [
                            const SizedBox(height: IdSpace.s8),
                            EmptyState(
                              icon: Icons.notifications_outlined,
                              title: _filter.isFiltered
                                  ? l10n.notifLogEmptyFilteredTitle
                                  : l10n.notifLogEmptyTitle,
                              body: _filter.isFiltered
                                  ? l10n.notifLogEmptyFilteredBody
                                  : l10n.notifLogEmptyBody,
                              action: _filter.isFiltered
                                  ? OutlinedButton(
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
                    : RefreshIndicator(
                        onRefresh: () => ref
                            .read(notificationLogListProvider(_filter).notifier)
                            .refresh(),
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
                              l10n.notifLogSubtitle,
                              style: t.caption.copyWith(color: c.textMuted),
                            ),
                            const SizedBox(height: IdSpace.s3),
                            for (var i = 0; i < value.items.length; i++) ...[
                              if (i > 0) const SizedBox(height: IdSpace.s2),
                              _DeliveryCard(
                                delivery: value.items[i],
                                isBusy: _busyIds.contains(value.items[i].id),
                                onOpenOrder:
                                    value.items[i].orderId != null
                                    ? () => _openOrder(value.items[i].orderId!)
                                    : null,
                                onRetry: () => unawaited(
                                  _confirmAndRetry(value.items[i]),
                                ),
                                onMarkHandled: () => unawaited(
                                  _confirmAndMarkHandled(value.items[i]),
                                ),
                              ),
                            ],
                            if (value.loadMoreError != null ||
                                value.hasMore) ...[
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
                                      style: t.caption.copyWith(
                                        color: c.danger,
                                      ),
                                    ),
                                    const SizedBox(height: IdSpace.s2),
                                    OutlinedButton.icon(
                                      onPressed: () => unawaited(
                                        ref
                                            .read(
                                              notificationLogListProvider(
                                                _filter,
                                              ).notifier,
                                            )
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
                                    key: const ValueKey<String>(
                                      'notif-log-load-more',
                                    ),
                                    onPressed: () => unawaited(
                                      ref
                                          .read(
                                            notificationLogListProvider(
                                              _filter,
                                            ).notifier,
                                          )
                                          .loadNextPage(),
                                    ),
                                    child: Text(l10n.notifLogLoadMore),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
              AsyncError<NotificationLogState>(:final error) => ErrorState(
                body: ApiFailure.from(error).userMessage(l10n),
                onRetry: () => unawaited(
                  ref
                      .read(notificationLogListProvider(_filter).notifier)
                      .retry(),
                ),
              ),
              _ => Semantics(
                key: const ValueKey<String>('notif-log-loading'),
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

class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard({
    required this.delivery,
    required this.isBusy,
    required this.onOpenOrder,
    required this.onRetry,
    required this.onMarkHandled,
  });

  final DeliveryDto delivery;
  final bool isBusy;
  final VoidCallback? onOpenOrder;
  final VoidCallback onRetry;
  final VoidCallback onMarkHandled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    final trimmedName = delivery.recipient.name?.trim();
    final displayName = (trimmedName != null && trimmedName.isNotEmpty)
        ? trimmedName
        : l10n.commonNoName;
    final telUri = buildTelUri(delivery.recipient.phone);
    final (statusLabel, statusTone) = _statusMeta(delivery.status, l10n);
    final kind = notificationKindLabel(delivery.type, l10n);
    final isOpen =
        delivery.handledAt == null &&
        delivery.status != PushDeliveryStatus.sent;

    return IdCard(
      key: ValueKey<String>('notif-log-row-${delivery.id}'),
      padding: const EdgeInsets.all(IdSpace.s4),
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
                    Wrap(
                      spacing: IdSpace.s2,
                      runSpacing: IdSpace.s1,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(displayName, style: t.title),
                        StatusChip(label: statusLabel, tone: statusTone),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatPhone(delivery.recipient.phone, l10n)} · ${_appLabel(delivery.app, l10n)}',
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
            ],
          ),
          const SizedBox(height: IdSpace.s2),
          Text(delivery.title, style: t.body.copyWith(fontWeight: FontWeight.w600)),
          if (kind != delivery.title)
            Text(kind, style: t.caption.copyWith(color: c.textMuted)),
          if (onOpenOrder != null && delivery.orderNumber != null) ...[
            const SizedBox(height: IdSpace.s1),
            InkWell(
              key: ValueKey<String>('notif-log-order-${delivery.id}'),
              borderRadius: BorderRadius.circular(IdRadius.sm),
              onTap: onOpenOrder,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: IdSize.touchTarget,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.notifLogOrderLink(delivery.orderNumber!),
                    style: t.orderId.copyWith(color: c.primary),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: IdSpace.s1),
          Text(delivery.reason, style: t.body),
          if (delivery.status == PushDeliveryStatus.failed ||
              delivery.status == PushDeliveryStatus.partial) ...[
            const SizedBox(height: 2),
            Text(
              delivery.deviceCount.toInt() == 1
                  ? l10n.notifLogPhonesRefusedSingular(
                      '${delivery.failedCount.toInt()}',
                      '1',
                    )
                  : l10n.notifLogPhonesRefusedPlural(
                      '${delivery.failedCount.toInt()}',
                      '${delivery.deviceCount.toInt()}',
                    ),
              style: t.caption.copyWith(color: c.textMuted),
            ),
          ],
          const SizedBox(height: 2),
          Text(
            formatIstDateTime(delivery.createdAt),
            style: t.caption.copyWith(color: c.textMuted),
          ),
          if (delivery.handledAt != null) ...[
            const SizedBox(height: 2),
            Text(
              delivery.handledByName != null &&
                      delivery.handledByName!.trim().isNotEmpty
                  ? l10n.notifLogHandledByLine(
                      delivery.handledByName!.trim(),
                      formatIstDateTime(delivery.handledAt!),
                    )
                  : l10n.notifLogHandledLine(
                      formatIstDateTime(delivery.handledAt!),
                    ),
              style: t.caption.copyWith(color: c.textMuted),
            ),
          ],
          if (isOpen) ...[
            if (!delivery.canRetry &&
                delivery.retryBlockedReason != null &&
                delivery.retryBlockedReason!.trim().isNotEmpty) ...[
              const SizedBox(height: IdSpace.s2),
              Text(
                delivery.retryBlockedReason!.trim(),
                style: t.caption.copyWith(color: c.textMuted),
              ),
            ],
            const SizedBox(height: IdSpace.s3),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: IdSpace.s2,
                runSpacing: IdSpace.s2,
                children: [
                  OutlinedButton.icon(
                    key: ValueKey<String>('notif-log-retry-${delivery.id}'),
                    onPressed: (!delivery.canRetry || isBusy) ? null : onRetry,
                    icon: const Icon(Icons.refresh, size: IdSize.iconSm),
                    label: Text(l10n.notifLogRetryButton),
                  ),
                  OutlinedButton.icon(
                    key: ValueKey<String>('notif-log-handled-${delivery.id}'),
                    onPressed: isBusy ? null : onMarkHandled,
                    icon: const Icon(Icons.done_all, size: IdSize.iconSm),
                    label: Text(l10n.notifLogMarkHandledButton),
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
