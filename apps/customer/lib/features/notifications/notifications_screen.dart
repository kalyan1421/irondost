import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/links.dart';
import '../../app/routes.dart';
import '../../core/slots.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/state_view.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../shell/open_target.dart';
import 'notifications.dart';

/// The inbox: what happened to the customer's orders and payments, newest first, grouped Today / Earlier.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.hasClients && _scroll.position.extentAfter < 400) {
        ref.read(notificationsProvider.notifier).loadMore();
      }
    });
    // Fresh each time it is opened: pushes arrive while the inbox is not on screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.invalidate(notificationsProvider);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _open(NotificationDto n) {
    ref.read(notificationsProvider.notifier).markRead(n.id);
    final link = ref.read(linkOpenerProvider).targetFor(notificationLink(n));
    if (link != null) {
      openTarget(context, ref, link);
      return;
    }
    final orderId = notificationOrderId(n);
    if (orderId != null) {
      context.push(Routes.order(orderId));
    } else if (n.type.contains('offer') || n.type.contains('promo')) {
      context.push(Routes.offers);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(notificationsProvider);
    final list = async.value;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.home),
        ),
        title: Text(context.l10n.notificationsTitle, style: context.text.titleLg),
        actions: [
          if ((list?.unread ?? 0) > 0)
            // With large text the label no longer fits beside the title, so it becomes an icon with the same name.
            if (MediaQuery.textScalerOf(context).scale(1) > 1.3)
              IconButton(
                tooltip: context.l10n.notificationsMarkAllRead,
                icon: const Icon(LucideIcons.checkCheck),
                onPressed: () =>
                    ref.read(notificationsProvider.notifier).markAllRead(),
              )
            else
              IdButton.text(label: context.l10n.notificationsMarkAllRead, onPressed: () =>
                    ref.read(notificationsProvider.notifier).markAllRead()),
          // Off the screen edge, like every other header action.
          const SizedBox(width: IdSpace.s4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(notificationsProvider);
          await ref
              .read(notificationsProvider.future)
              .then((_) {}, onError: (_) {});
        },
        child: async.when(
          loading: () => list == null
              ? const _Skeleton()
              : _Body(list: list, controller: _scroll, onOpen: _open),
          error: (e, _) => list != null
              ? _Body(list: list, controller: _scroll, onOpen: _open)
              : ListStateView(
                  icon: ApiFailure.from(e).isConnectivity
                      ? LucideIcons.wifiOff
                      : LucideIcons.circleAlert,
                  tone: StateTone.danger,
                  announce: true,
                  title: context.l10n.notificationsLoadFailed,
                  body: ApiFailure.from(e).isConnectivity
                      ? context.l10n.accountOffline
                      : context.l10n.notificationsTryLater,
                  action: IdButton.tonal(
                    label: context.l10n.commonTryAgain,
                    icon: LucideIcons.refreshCw,
                    onPressed: () => ref.invalidate(notificationsProvider),
                  ),
                ),
          data: (list) => list.items.isEmpty
              ? ListStateView(
                  icon: LucideIcons.bell,
                  title: context.l10n.notificationsEmptyTitle,
                  body: context.l10n.notificationsEmptyBody,
                )
              : _Body(list: list, controller: _scroll, onOpen: _open),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.list,
    required this.controller,
    required this.onOpen,
  });

  final NotificationList list;
  final ScrollController controller;
  final void Function(NotificationDto) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.text;
    final c = context.colors;
    final today = [
      for (final n in list.items)
        if (isTodayIst(n.createdAt)) n,
    ];
    final earlier = [
      for (final n in list.items)
        if (!isTodayIst(n.createdAt)) n,
    ];

    // One card per day group, with dividers between its rows (not a card per notification as well).
    List<Widget> section(
      String title,
      List<NotificationDto> items, {
      bool first = false,
    }) => [
      Padding(
        padding: EdgeInsets.only(
          top: first ? 0 : IdSpace.s5,
          bottom: IdSpace.s3,
        ),
        child: Semantics(
          header: true,
          child: Text(title, style: t.labelSm.copyWith(color: c.textMuted)),
        ),
      ),
      IdListGroup(
        children: [
          for (final n in items) _Row(notification: n, onTap: () => onOpen(n)),
        ],
      ),
    ];

    return ListView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        IdSpace.s5,
        IdSpace.s5,
        IdSpace.s5,
        IdSpace.s6,
      ),
      children: [
        if (today.isNotEmpty) ...section(context.l10n.commonToday, today, first: true),
        if (earlier.isNotEmpty)
          ...section(context.l10n.notificationsEarlier, earlier, first: today.isEmpty),
        if (list.hasMore)
          list.moreFailed
              ? Center(
                  child: IdButton.text(
                    label: context.l10n.notificationsLoadMoreFailed,
                    icon: LucideIcons.refreshCw,
                    onPressed: () =>
                        ref.read(notificationsProvider.notifier).loadMore(),
                  ),
                )
              : const Padding(
                  padding: EdgeInsets.all(IdSpace.s5),
                  child: Center(
                    child: SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  ),
                ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.notification, required this.onTap});

  final NotificationDto notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final n = notification;
    final unread = n.readAt == null;
    final (icon, fg) = _look(context, n);

    return Semantics(
      button: true,
      label: context.l10n.notificationsRowSemantics(
        unread ? 'unread' : 'read', // l10n-ignore: select value
        n.title,
        n.body,
        notificationTime(n.createdAt),
      ),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(IdSpace.s4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: IdSize.iconMd, color: fg),
              const SizedBox(width: IdSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      n.title,
                      style: t.title.copyWith(
                        fontWeight: unread ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(n.body, style: t.body.copyWith(color: c.textMuted)),
                    if (notificationImageUrl(n) case final image?) ...[
                      const SizedBox(height: IdSpace.s2),
                      _CampaignImage(url: image),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      notificationTime(n.createdAt),
                      style: t.caption.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ),
              if (unread)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 8, left: IdSpace.s2),
                  decoration: BoxDecoration(
                    color: c.primary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Icon and colours for what the notification is about.
  (IconData, Color) _look(BuildContext context, NotificationDto n) {
    final c = context.colors;
    if (n.type == 'payment_received' || n.type == 'refund_processed') {
      return (
        n.type == 'payment_received'
            ? LucideIcons.circleCheck
            : LucideIcons.refreshCw,
        c.success,
      );
    }
    if (n.type == 'dues_reminder') return (LucideIcons.circleAlert, c.warning);
    if (n.type == 'refund_failed') {
      return (LucideIcons.circleAlert, c.warning);
    }
    if (n.type == 'campaign') return (LucideIcons.megaphone, c.primary);
    if (n.type.contains('offer') || n.type.contains('promo')) {
      return (LucideIcons.badgePercent, c.textMuted);
    }
    final status = n.data is Map ? (n.data as Map)['status'] : null;
    final icon = switch (status) {
      'PICKUP_ASSIGNED' ||
      'DELIVERY_ASSIGNED' ||
      'OUT_FOR_DELIVERY' => LucideIcons.truck,
      'PICKED_UP' => LucideIcons.shirt,
      'PROCESSING' || 'READY_FOR_DELIVERY' => LucideIcons.washingMachine,
      'DELIVERED' => LucideIcons.packageCheck,
      'CANCELLED' => LucideIcons.circleX,
      _ =>
        n.type.startsWith('refund')
            ? LucideIcons.refreshCw
            : LucideIcons.package,
    };
    return (icon, c.primary);
  }
}

/// A campaign's picture: a wide rounded banner. A picture that fails to load leaves a plain tile.
class _CampaignImage extends StatelessWidget {
  const _CampaignImage({required this.url});
  final String url;

  @override
  Widget build(BuildContext context) => ClipRRect(
    key: const ValueKey('notification-image'),
    borderRadius: BorderRadius.circular(IdRadius.md),
    child: AspectRatio(
      aspectRatio: 2,
      child: LayoutBuilder(
        builder: (context, box) => Image.network(
        url,
        fit: BoxFit.cover,
        // Decode at the size it is shown, not the upload's full size.
        cacheWidth: box.maxWidth.isFinite ? (box.maxWidth * MediaQuery.devicePixelRatioOf(context)).round() : null,
        excludeFromSemantics: true,
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : ColoredBox(color: context.colors.surfaceSoft),
        errorBuilder: (context, _, _) =>
            ColoredBox(color: context.colors.surfaceSoft),
        ),
      ),
    ),
  );
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget block(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: c.surfaceSoft,
        borderRadius: BorderRadius.circular(IdRadius.sm),
      ),
    );
    return Semantics(
      label: context.l10n.notificationsLoading,
      child: ExcludeSemantics(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(IdSpace.s5),
          children: [
            for (var i = 0; i < 4; i++) ...[
              IdCard(
                child: Row(
                  children: [
                    block(IdSize.iconMd, IdSize.iconMd),
                    const SizedBox(width: IdSpace.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FractionallySizedBox(
                            widthFactor: .65,
                            child: block(double.infinity, 16),
                          ),
                          const SizedBox(height: 8),
                          FractionallySizedBox(
                            widthFactor: .9,
                            child: block(double.infinity, 14),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: IdSpace.s3),
            ],
          ],
        ),
      ),
    );
  }
}
