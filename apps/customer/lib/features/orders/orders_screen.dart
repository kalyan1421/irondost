import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/order_card.dart';
import '../../design/widgets/screen_backdrop.dart';
import '../../design/widgets/state_view.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../basket/basket.dart';
import '../catalogue/booking_entry.dart';
import '../catalogue/catalogue.dart';
import 'dues.dart';
import 'order_detail_screen.dart' show bookAgain;
import 'orders_list.dart';
import 'pay_due.dart';

/// The Orders tab: active orders and past ones, newest first, a page at a time.
class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  Scope _scope = Scope.active;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final l10n = context.l10n;
    final activeTotal = ref.watch(
      ordersListProvider(Scope.active).select((v) => v.value?.total ?? 0),
    );

    return ScreenBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    IdSpace.s5,
                    IdSpace.s2,
                    IdSpace.s5,
                    IdSpace.s3,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(l10n.ordersScreenTitle, style: t.pageTitle),
                      ),
                      const SizedBox(height: IdSpace.s3),
                      SegmentedTabs(
                        label: l10n.ordersScreenFilterLabel,
                        options: [
                          activeTotal > 0
                              ? l10n.ordersScreenActiveCount(activeTotal)
                              : l10n.ordersScreenActive,
                          l10n.ordersScreenPast,
                        ],
                        selected: _scope == Scope.active ? 0 : 1,
                        onSelect: (i) => setState(
                          () => _scope = i == 0 ? Scope.active : Scope.past,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Large text must never push the list off the screen: the banner scrolls inside a share of it.
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.4,
              ),
              child: const SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: IdSpace.s5),
                child: DuesBanner(bottomGap: IdSpace.s3),
              ),
            ),
            Expanded(
              child: _Orders(key: ValueKey(_scope), scope: _scope),
            ),
          ],
        ),
      ),
    );
  }
}

class _Orders extends ConsumerStatefulWidget {
  const _Orders({super.key, required this.scope});
  final Scope scope;

  @override
  ConsumerState<_Orders> createState() => _OrdersState();
}

class _OrdersState extends ConsumerState<_Orders> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.hasClients && _scroll.position.extentAfter < 400) {
        ref.read(ordersListProvider(widget.scope).notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = widget.scope;
    final orders = ref.watch(ordersListProvider(scope));
    // Price-list photos by item id, so a card can show the first item's photo.
    final photos = {
      for (final c
          in ref.watch(servicesProvider).value ?? const <CatalogCategoryDto>[])
        for (final i in c.items)
          if (i.imageUrl != null) i.id: i.imageUrl,
    };
    final l10n = context.l10n;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(ordersListProvider(scope));
        ref.invalidate(duesProvider);
        await ref
            .read(ordersListProvider(scope).future)
            .then((_) {}, onError: (_) {});
      },
      child: orders.when(
        loading: () => const _Skeleton(),
        error: (e, _) => ListStateView(
          icon: ApiFailure.from(e).isConnectivity
              ? LucideIcons.wifiOff
              : LucideIcons.circleAlert,
          tone: StateTone.danger,
          announce: true,
          title: l10n.ordersScreenLoadError,
          body: ApiFailure.from(e).isConnectivity
              ? l10n.ordersScreenOffline
              : l10n.ordersScreenTryLater,
          action: IdButton.tonal(
            label: l10n.commonTryAgain,
            icon: LucideIcons.refreshCw,
            onPressed: () => ref.invalidate(ordersListProvider(scope)),
          ),
        ),
        data: (list) {
          if (list.items.isEmpty) {
            // Clothes already in the basket: the next step is to book them, from either tab.
            final review = ref.watch(basketProvider).isEmpty
                ? null
                : IdButton(
                    label: l10n.cartBarReviewBasket,
                    onPressed: () => context.go(Routes.basket),
                  );
            return scope == Scope.active
                ? ListStateView(
                    art: 'assets/services/wash-and-iron-3d.png',
                    title: l10n.ordersScreenNoActiveTitle,
                    body: l10n.ordersScreenNoActiveBody,
                    action:
                        review ??
                        IdButton(
                          label: l10n.ordersScreenGoHome,
                          onPressed: () => context.go(Routes.home),
                        ),
                  )
                : ListStateView(
                    art: 'assets/services/ironing-3d.png',
                    title: l10n.ordersScreenNoPastTitle,
                    body: l10n.ordersScreenNoPastBody,
                    action:
                        review ??
                        IdButton.outline(
                          label: l10n.homeScreenBookPickup,
                          onPressed: () => startBooking(context, ref),
                        ),
                  );
          }
          return ListView.separated(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              IdSpace.s5,
              IdSpace.s5,
              IdSpace.s5,
              IdSpace.s6,
            ),
            itemCount: list.items.length + (list.hasMore ? 1 : 0),
            separatorBuilder: (_, _) => const SizedBox(height: IdSpace.s3),
            itemBuilder: (_, i) {
              if (i == list.items.length) {
                return _MoreFooter(
                  list: list,
                  onRetry: () =>
                      ref.read(ordersListProvider(scope).notifier).loadMore(),
                );
              }
              final order = list.items[i];
              return OrderCard(
                key: ValueKey(order.id),
                order: order,
                photoUrl: photos[order.items.firstOrNull?.catalogItemId],
                onOpen: () =>
                    context.push(Routes.order(order.id), extra: order),
                onPay: () => showPayDueSheet(context, order),
                onRepeat: () => bookAgain(context, ref, order),
                onReschedule: () =>
                    context.push(Routes.reschedule(order.id), extra: order),
              );
            },
          );
        },
      ),
    );
  }
}

class _MoreFooter extends StatelessWidget {
  const _MoreFooter({required this.list, required this.onRetry});
  final OrderList list;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (list.moreFailed) {
      return Center(
        child: IdButton.text(
          label: context.l10n.ordersScreenLoadMoreFailed,
          icon: LucideIcons.refreshCw,
          onPressed: onRetry,
        ),
      );
    }
    return const Padding(
      padding: EdgeInsets.all(IdSpace.s5),
      child: Center(
        child: SizedBox.square(
          dimension: 24,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      ),
    );
  }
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
      label: context.l10n.ordersScreenLoading,
      child: ExcludeSemantics(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(IdSpace.s5),
          children: [
            for (var i = 0; i < 3; i++) ...[
              IdCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FractionallySizedBox(
                      widthFactor: .5,
                      child: block(double.infinity, 20),
                    ),
                    const SizedBox(height: IdSpace.s3),
                    FractionallySizedBox(
                      widthFactor: .8,
                      child: block(double.infinity, 14),
                    ),
                    const SizedBox(height: IdSpace.s3),
                    FractionallySizedBox(
                      widthFactor: .6,
                      child: block(double.infinity, 14),
                    ),
                    const SizedBox(height: IdSpace.s3),
                    block(96, IdSize.touchTarget),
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
