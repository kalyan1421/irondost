import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../core/money.dart';
import '../../core/order_missed.dart';
import '../../core/order_status.dart';
import '../../core/order_text.dart';
import '../../core/slots.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/surfaces.dart';
import '../../design/widgets/address_card.dart' show addressLabelText;
import '../../design/widgets/id_button.dart';
import '../../design/widgets/screen_backdrop.dart';
import '../../design/widgets/item_photo.dart';
import '../../design/widgets/service_art.dart';
import '../../l10n/l10n.dart';
import '../addresses/addresses_controller.dart';
import '../addresses/addresses_screen.dart';
import '../area_interest/tell_me_card.dart';
import '../catalogue/catalogue.dart';
import '../catalogue/booking_entry.dart';
import '../catalogue/laundry.dart';
import '../notifications/notifications.dart';
import '../offers/promo_code.dart';
import '../offers/promotions.dart';
import '../orders/delivery_code_card.dart';
import '../orders/order_detail_screen.dart' show bookAgain;
import '../orders/orders_list.dart';
import '../shell/scroll_header.dart';
import '../startup/update_prompt.dart';
import 'banners.dart';
import 'first_pickup.dart';
import 'home_layout.dart';
import 'how_it_works.dart';
import 'offer_banners.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    final addresses = ref.watch(addressesProvider);
    final address = ref.watch(selectedAddressProvider);
    return ScreenBackdrop(
      child: ScrollHeaderScope(
        builder: (context, scrolled) => Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: scrolledHeaderColor(context, scrolled),
            // The fill and hairline come from scrolledHeaderColor/Shape; no extra Material lift on top.
            scrolledUnderElevation: 0,
            shape: scrolledHeaderShape(context, scrolled),
            toolbarHeight: 64,
            leadingWidth: 46 + IdSpace.s5 + IdSpace.s3,
            leading: const Padding(
              padding: EdgeInsets.only(left: IdSpace.s5),
              child: Center(child: _BrandAvatar()),
            ),
            titleSpacing: IdSpace.s3,
            actions: [
              Consumer(
                builder: (context, ref, _) {
                  final unread = ref.watch(unreadCountProvider);
                  return IconButton(
                    tooltip: unread > 0
                        ? context.l10n.homeScreenNotificationsUnread(unread)
                        : context.l10n.homeScreenNotifications,
                    onPressed: () => context.push(Routes.notifications),
                    style: IconButton.styleFrom(
                      backgroundColor: c.surface,
                      fixedSize: const Size(46, 46),
                      elevation: 3,
                      shadowColor: c.royal.withValues(alpha: 0.3),
                    ),
                    icon: Badge(
                      isLabelVisible: unread > 0,
                      smallSize: 8,
                      backgroundColor: c.danger,
                      child: const Icon(LucideIcons.bell),
                    ),
                  );
                },
              ),
              const SizedBox(width: IdSpace.s2),
            ],
            title: Semantics(
              button: true,
              label: context.l10n.homeScreenAddressSemantics(
                address == null
                    ? ''
                    : addressLabelText(context.l10n, address.label),
              ),
              excludeSemantics: true,
              child: InkWell(
                onTap: addresses.hasValue
                    ? () => showAddressPicker(context)
                    : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: IdSize.touchTarget,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.homeScreenPickupAndDelivery,
                        style: t.caption.copyWith(color: c.textMuted),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              address == null
                                  ? context.l10n.homeScreenAddAddress
                                  : [
                                      addressLabelText(
                                        context.l10n,
                                        address.label,
                                      ),
                                      if (_area(address) != null)
                                        _area(address)!,
                                    ].join(' · '),
                              style: t.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: IdSpace.s1),
                          Icon(
                            LucideIcons.chevronDown,
                            size: IdSize.iconSm,
                            color: c.text,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(catalogProvider);
              ref.invalidate(promotionsProvider);
              ref.invalidate(bannersProvider);
              ref.invalidate(ordersListProvider(Scope.active));
              ref.invalidate(ordersListProvider(Scope.past));
              await ref
                  .read(catalogProvider.future)
                  .catchError((_) => <CatalogCategoryDto>[]);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                IdSpace.s5,
                IdSpace.s6,
                IdSpace.s5,
                IdSpace.s8,
              ),
              // Each section brings its own space above it and renders nothing at all when it has nothing to show, so a
              // missing banner or order card never leaves a hole between the sections either side of it.
              children: [
                const UpdatePromptBanner(),
                // An order under way comes first: it is what the customer opens the app to check.
                const _ActiveOrder(first: true),
                if (address != null && !address.serviceable) ...[
                  _OutOfArea(address),
                  const SizedBox(height: homeSectionGap),
                ],
                const _SearchPill(),
                const FirstPickupCard(),
                const _PromoBanner(),
                HomeSection(
                  title: context.l10n.homeScreenEverythingForClothes,
                  child: const _ServiceTiles(),
                ),
                const _ActiveOrder(),
                const _RepeatLast(),
                const OfferBanners(),
                const _PopularPrices(),
                const _Spaced(_DoorstepBanner()),
                const _Spaced(_HowItWorksCard()),
                const _Spaced(_TagLine()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Space between a section heading and its content, and between cards in one group.
const double _innerGap = IdSpace.s3;

/// A block that always shows, with the one Home section gap above it.
class _Spaced extends StatelessWidget {
  const _Spaced(this.child);
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: homeSectionGap),
    child: child,
  );
}

String? _area(AddressDto a) => a.area ?? a.street;

class _OutOfArea extends StatelessWidget {
  const _OutOfArea(this.address);
  final AddressDto address;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        context.l10n.homeScreenNotInAreaYet(address.area ?? address.city),
        style: context.text.title.copyWith(color: context.colors.warning),
      ),
      const SizedBox(height: IdSpace.s1),
      Text(
        context.l10n.homeScreenChooseAnotherAddress,
        style: context.text.body,
      ),
      IdButton.text(
        label: context.l10n.homeScreenChangeAddress,
        onPressed: () => showAddressPicker(context),
      ),
      const SizedBox(height: IdSpace.s2),
      TellMeWhenHere(
        addressId: address.id,
        place: address.area ?? address.city,
      ),
    ],
  );
}

/// The order under way. With [first] it is the card at the top of Home, shown only when there is an order; without it,
/// in its place among the sections, it shows only while the orders load or when they could not be loaded.
class _ActiveOrder extends ConsumerWidget {
  const _ActiveOrder({this.first = false});
  final bool first;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersListProvider(Scope.active));
    final order = orders.value?.items.firstOrNull;
    if (first && order == null) return const SizedBox.shrink();
    if (!first && order != null) return const SizedBox.shrink();
    if (order == null) {
      if (orders.hasError) {
        return Padding(
          padding: const EdgeInsets.only(top: _innerGap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.homeScreenCouldNotLoadActive,
                style: context.text.body.copyWith(
                  color: context.colors.textMuted,
                ),
              ),
              IdButton.text(
                label: context.l10n.commonTryAgain,
                onPressed: () =>
                    ref.invalidate(ordersListProvider(Scope.active)),
              ),
            ],
          ),
        );
      }
      if (orders.isLoading) {
        return Padding(
          padding: const EdgeInsets.only(top: _innerGap),
          child: Semantics(
            label: context.l10n.homeScreenLoadingActive,
            child: Container(height: 64, color: context.colors.surfaceSoft),
          ),
        );
      }
      return const SizedBox.shrink();
    }
    final c = context.colors;
    final missed = deliveryEstimateMissed(order);
    // The pickup window has ended and nobody came: not something to "track", the customer needs a new time.
    final pickupLate = pickupMissed(order);
    final waitingForPickup =
        order.status == OrderStatus.pending ||
        order.status == OrderStatus.pickupAssigned;
    final total = orders.value?.total ?? 0;
    final when =
        '${dayLong(waitingForPickup ? order.pickupDate : order.deliveryDate)}, ${windowFromLabel(waitingForPickup ? order.pickupSlotLabel : order.deliverySlotLabel)}';
    return Padding(
      padding: const EdgeInsets.only(bottom: homeSectionGap),
      child: _SoftCard(
        color: missed || pickupLate ? c.warningSoft : c.surface,
        padding: const EdgeInsets.fromLTRB(
          IdSpace.s4,
          IdSpace.s3,
          IdSpace.s2,
          IdSpace.s3,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: pickupLate ? c.surface : context.foamTile,
                    borderRadius: BorderRadius.circular(IdRadius.tile),
                  ),
                  child: Icon(
                    pickupLate ? LucideIcons.calendarClock : LucideIcons.truck,
                    size: IdSize.iconMd,
                    color: pickupLate ? c.warning : c.ocean,
                  ),
                ),
                const SizedBox(width: IdSpace.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pickupLate
                            ? context.l10n.homeScreenMissedPickup
                            : order.status.customerLabel,
                        style: context.text.title.copyWith(
                          fontWeight: FontWeight.w700,
                          color: pickupLate ? c.warning : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        keepWindowTogether(
                          pickupLate
                              ? context.l10n.homeScreenWasDue(when)
                              : waitingForPickup
                              ? context.l10n.homeScreenPickupWhen(when)
                              : missed
                              ? context.l10n.homeScreenDeliveryMissedWhen(when)
                              : context.l10n.homeScreenDeliveryWhen(when),
                        ),
                        style: context.text.caption.copyWith(
                          color: context.colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Semantics(
                  label: pickupLate
                      ? context.l10n.homeScreenMissedPickupSemantics(
                          order.orderNumber,
                        )
                      : context.l10n.homeScreenTrackOrderSemantics(
                          order.orderNumber,
                        ),
                  excludeSemantics: true,
                  button: true,
                  child: IdButton.text(label: pickupLate
                          ? context.l10n.homeScreenPickNewTime
                          : context.l10n.homeScreenTrack, onPressed: () =>
                        context.push(Routes.order(order.id), extra: order)),
                ),
              ],
            ),
            if (deliveryCodeOf(order) case final code?)
              Padding(
                padding: const EdgeInsets.only(top: IdSpace.s2, right: IdSpace.s2),
                child: DeliveryCodeLine(code: code),
              ),
            if (total > 1)
              Align(
                alignment: Alignment.centerLeft,
                child: IdButton.text(
                  label: context.l10n.homeScreenViewAllActive(total.toInt()),
                  onPressed: () => context.go(Routes.orders),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RepeatLast extends ConsumerWidget {
  const _RepeatLast();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(ordersListProvider(Scope.active)).value;
    if (active == null || active.items.isNotEmpty) {
      return const SizedBox.shrink();
    }
    final past =
        ref.watch(ordersListProvider(Scope.past)).value?.items ?? const [];
    final last = past
        .where((o) => o.status == OrderStatus.delivered)
        .firstOrNull;
    if (last == null) return const SizedBox.shrink();
    // The same items bookAgain would put in the basket: those still in the price list.
    final pieces = last.items
        .where((i) => i.catalogItemId != null)
        .fold<num>(0, (a, i) => a + i.quantity)
        .toInt();
    if (pieces == 0) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.centerLeft,
      child: IdButton.text(
        label: context.l10n.homeScreenRepeatLast(pieces),
        icon: LucideIcons.repeat,
        onPressed: () => bookAgain(context, ref, last, toCheckout: true),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------
// Home sections

/// A white rounded card with a soft shadow: the surface used across the tab screens.
class _SoftCard extends StatelessWidget {
  const _SoftCard({
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(IdSpace.s4),
  });

  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: idCardDecoration(context, color: color),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// "What needs freshening today?": opens item search. A slowly turning sky, royal and sun ring runs around it.
class _SearchPill extends ConsumerStatefulWidget {
  const _SearchPill();

  @override
  ConsumerState<_SearchPill> createState() => _SearchPillState();
}

class _SearchPillState extends ConsumerState<_SearchPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  /// Widget tests wait for the screen to settle, which a ring that never stops would prevent.
  static final _underTest = Platform.environment.containsKey('FLUTTER_TEST');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect "Reduce motion": the ring stays still.
    final still = _underTest || MediaQuery.disableAnimationsOf(context);
    if (still) {
      _spin.stop();
    } else if (!_spin.isAnimating) {
      _spin.repeat();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const radius = 22.0;
    const ring = 3.0;
    return Semantics(
      button: true,
      label: context.l10n.homeScreenSearchSemantics,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: c.royal.withValues(alpha: 0.10),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: AnimatedBuilder(
          animation: _spin,
          builder: (context, child) => DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: SweepGradient(
                colors: [c.sky, c.royal, c.sun, c.sky],
                stops: const [0, 0.4, 0.7, 1],
                transform: GradientRotation(_spin.value * 2 * math.pi),
              ),
            ),
            child: child,
          ),
          child: Padding(
            padding: const EdgeInsets.all(ring),
            child: Material(
              color: c.surface,
              borderRadius: BorderRadius.circular(radius - ring),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => startBooking(context, ref, search: true),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 54),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: IdSpace.s4),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.search,
                          size: IdSize.iconMd,
                          color: c.text,
                        ),
                        const SizedBox(width: IdSpace.s3),
                        Expanded(
                          child: Text(
                            context.l10n.homeScreenSearchPrompt,
                            style: context.text.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The running offer on a deep brand blue panel: the shirt price big on the left, the offer and its code on the right.
/// Hidden when there is no offer running.
class _PromoBanner extends ConsumerWidget {
  const _PromoBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final promo = ref.watch(promotionsProvider).value?.firstOrNull;
    if (promo == null) return const SizedBox.shrink();
    final categories =
        ref.watch(servicesProvider).value ?? const <CatalogCategoryDto>[];
    final laundryShirt = _shirtIn(laundryCategoryOf(categories));
    final shirt = laundryShirt ?? _ironingShirt(categories);
    final l = context.l10n;
    final priceLabel = laundryShirt != null
        ? l.homeScreenWashedAndIroned
        : l.homeScreenPerShirt;
    final c = context.colors;
    final t = context.text;
    const white = Colors.white; // token-ignore: text on the deep royal banner, the same in both themes
    final banner = Semantics(
      container: true,
      label: shirt == null
          ? l.homeScreenPromoSemantics(
              promo.title,
              promoTerms(promo),
              promo.code,
            )
          : l.homeScreenPromoSemanticsShirt(
              promo.title,
              promoTerms(promo),
              promo.code,
              rupees(shirt.effectivePricePaise),
            ),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(IdRadius.banner),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [c.royalDeep, c.royalDeeper],
          ),
          boxShadow: [
            BoxShadow(
              color: c.royalDeeper.withValues(alpha: 0.28),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(IdRadius.full),
              border: Border.all(
                color: white.withValues(alpha: 0.85),
                width: 1.5,
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 136),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  IdSpace.s4,
                  IdSpace.s3,
                  IdSpace.s3,
                  IdSpace.s3,
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (shirt != null)
                        Flexible(
                          flex: 5,
                          child: Padding(
                            padding: const EdgeInsets.only(right: IdSpace.s3),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        '${rupees(shirt.effectivePricePaise)}*',
                                        style: t.display.copyWith(
                                          color: c.sun,
                                          fontSize: 50, // token-ignore: the promo's big offer figure
                                          height: 1.05,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.only(left: 28),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          priceLabel,
                                          style: t.titleLg.copyWith(
                                            color: c.sun,
                                            fontStyle: FontStyle.italic,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    const ServiceArtImage(
                                      ServiceArt.ironing,
                                      size: 36,
                                    ),
                                    const SizedBox(width: IdSpace.s2),
                                    Flexible(
                                      child: Text(
                                        l.homeScreenJustForYou,
                                        style: t.label.copyWith(
                                          color: white,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      Expanded(
                        flex: 6,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  promo.title,
                                  textAlign: TextAlign.end,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.title.copyWith(
                                    color: white,
                                    fontStyle: FontStyle.italic,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: IdSpace.s2),
                                InkWell(
                                  borderRadius: BorderRadius.circular(IdRadius.sm),
                                  onTap: () =>
                                      copyPromoCode(context, promo.code),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minHeight: IdSize.touchTarget,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          l.homeScreenUseCode,
                                          textAlign: TextAlign.end,
                                          style: t.labelSm.copyWith(
                                            color: white,
                                            fontStyle: FontStyle.italic,
                                            fontWeight: FontWeight.w700,
                                            height: 1,
                                          ),
                                        ),
                                        const SizedBox(width: IdSpace.s2),
                                        Flexible(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: c.sun,
                                              borderRadius:
                                                  BorderRadius.circular(IdRadius.sm),
                                              boxShadow: const [
                                                BoxShadow(
                                                  color: Color(0x40000000), // token-ignore: code chip shadow on the deep royal banner
                                                  blurRadius: 8,
                                                  offset: Offset(0, 3),
                                                ),
                                              ],
                                            ),
                                            child: Text(
                                              promo.code,
                                              style: t.title.copyWith(
                                                color: c.ink,
                                                fontStyle: FontStyle.italic,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    l.homeScreenTermsApply,
                                    style: t.caption.copyWith(color: white),
                                  ),
                                ),
                                const SizedBox(width: IdSpace.s2),
                                const Icon(
                                  LucideIcons.mapPin,
                                  size: IdSize.iconMd,
                                  color: white,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: homeSectionGap),
      child: banner,
    );
  }
}

/// The category slug whose name, slug or items mention [key]; null when the catalogue has nothing like it.
String? _serviceFor(List<CatalogCategoryDto> categories, String key) {
  for (final c in categories) {
    if ('${c.slug} ${c.name}'.toLowerCase().contains(key)) return c.slug;
  }
  for (final c in categories) {
    if (c.items.any((i) => i.name.toLowerCase().contains(key))) return c.slug;
  }
  return null;
}

/// The service a Home tile opens: the category with [slug], else the first whose slug or name contains [key].
CatalogCategoryDto? _category(
  List<CatalogCategoryDto> categories,
  String slug,
  String key,
) =>
    categories.where((c) => c.slug == slug).firstOrNull ??
    categories
        .where((c) => '${c.slug} ${c.name}'.toLowerCase().contains(key))
        .firstOrNull;

/// The cheapest item in [category], or null.
CatalogItemDto? _cheapestIn(CatalogCategoryDto? category) {
  final items = [...?category?.items]
    ..sort((a, b) => a.effectivePricePaise.compareTo(b.effectivePricePaise));
  return items.firstOrNull;
}

/// Whole days a service takes, from its turnaround in hours (at least 1).
int _days(CatalogCategoryDto? category) {
  final hours = category?.turnaroundHours.toInt() ?? 24;
  return hours <= 24 ? 1 : (hours / 24).round();
}

/// The Home service tiles. Wash & Fold and Dry Cleaning lead (the two biggest tiles, from 30 November 2026);
/// Wash & Iron and Ironing sit under them, and a wide tile below opens blankets, quilts and curtains.
class _ServiceTiles extends ConsumerWidget {
  const _ServiceTiles();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories =
        ref.watch(servicesProvider).value ?? const <CatalogCategoryDto>[];
    final hasOffer = ref.watch(promotionsProvider).value?.isNotEmpty ?? false;
    final washFold = _category(categories, 'wash-and-fold', 'fold');
    final dryClean = categories
        .where((c) => mentionsDryCleaning('${c.slug} ${c.name}'))
        .firstOrNull;
    final washIron = _category(categories, 'wash-and-iron', 'wash');
    final ironing = _category(categories, 'ironing', 'iron');
    final home = _category(categories, 'home-and-bulky', 'home');
    final l = context.l10n;

    String? priced(CatalogItemDto? item, String Function(String) label) =>
        item == null ? null : label(rupees(item.effectivePricePaise));
    void open(CatalogCategoryDto? c, String key) => startBooking(
      context,
      ref,
      service: c?.slug ?? _serviceFor(categories, key),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Tile(
                    art: ServiceArt.washFold,
                    render: 'assets/services/wash-and-fold-3d.png',
                    eyebrow: hasOffer
                        ? l.homeScreenOffersOn
                        : l.homeScreenBackInDays(_days(washFold)),
                    title: l.homeScreenWashFold,
                    detail:
                        priced(_cheapestIn(washFold), l.homeScreenFromPrice) ??
                        l.homeScreenWashedFolded,
                    minHeight: 196,
                    artSize: 108,
                    onTap: () => open(washFold, 'fold'),
                  ),
                  const SizedBox(height: _innerGap),
                  _Tile(
                    art: ServiceArt.laundry,
                    eyebrow: l.homeScreenWashedIroned,
                    title: l.homeScreenWashIron,
                    detail:
                        priced(_shirtIn(washIron), l.homeScreenShirtPrice) ??
                        l.homeScreenWashIronFold,
                    minHeight: 140,
                    artSize: 84,
                    onTap: () => open(washIron, 'wash'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: _innerGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Tile(
                    art: ServiceArt.dryClean,
                    eyebrow: l.homeScreenSareesSuits,
                    title: l.homeScreenDryCleaning,
                    detail:
                        priced(_shirtIn(dryClean), l.homeScreenShirtPrice) ??
                        l.homeScreenBackInDays(_days(dryClean)),
                    minHeight: 196,
                    artSize: 112,
                    onTap: () => open(dryClean, 'dry'),
                  ),
                  const SizedBox(height: _innerGap),
                  _Tile(
                    art: ServiceArt.ironing,
                    eyebrow: l.homeScreenPressedAndNeat,
                    title: l.homeScreenIroning,
                    detail:
                        priced(_shirtIn(ironing), l.homeScreenShirtPrice) ??
                        l.homeScreenShirtsTrousers,
                    minHeight: 140,
                    artSize: 84,
                    onTap: () => open(ironing, 'iron'),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (home != null) ...[
          const SizedBox(height: _innerGap),
          _Tile(
            art: ServiceArt.washFold,
            render: 'assets/services/home-and-bulky-3d.png',
            eyebrow: l.homeScreenQuiltsSofa,
            title: l.homeScreenHomeBulky,
            detail:
                priced(_cheapestIn(home), l.homeScreenFromPrice) ??
                l.homeScreenBackInDays(_days(home)),
            minHeight: 110,
            artSize: 92,
            onTap: () => open(home, 'home'),
          ),
        ],
      ],
    );
  }
}

/// One Home service tile. Every tile has the same anatomy: a short eyebrow, the service name, one line of price or
/// benefit, and a 3D picture that breaks out of the card's bottom-right corner.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.art,
    this.render,
    required this.eyebrow,
    required this.title,
    required this.detail,
    required this.minHeight,
    required this.artSize,
    required this.onTap,
  });

  /// How far the picture reaches past the card's right and bottom edges. Kept under the gap between cards.
  static const double _bleed = 10;

  final ServiceArt art;

  /// A 3D render to use instead of the one [art] maps to.
  final String? render;
  final String eyebrow;
  final String title;
  final String detail;
  final double minHeight;
  final double artSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final radius = BorderRadius.circular(IdRadius.card);
    final text = Padding(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow,
            style: t.caption.copyWith(color: c.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(title, style: t.titleLg),
          const SizedBox(height: 2),
          Text(
            detail,
            style: t.body.copyWith(color: c.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
    return Semantics(
      button: true,
      label: '$title. $eyebrow. $detail',
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.passthrough,
        children: [
          // The card: its own size comes from the text, at least minHeight.
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: context.shadows.soft,
            ),
            child: Material(
              color: c.surface,
              borderRadius: radius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: minHeight),
                  child: Opacity(opacity: 0, child: text),
                ),
              ),
            ),
          ),
          // The picture breaks out of the corner; taps fall through to the card.
          Positioned(
            right: -_bleed,
            bottom: -_bleed,
            child: IgnorePointer(
              child: _TileArt(art, size: artSize, render: render),
            ),
          ),
          // The words sit above the picture so they always read.
          Positioned(
            left: 0,
            top: 0,
            right: 0,
            child: IgnorePointer(child: text),
          ),
        ],
      ),
    );
  }
}

/// Which item each service shows in Popular prices, by service slug: the first item whose name contains the first
/// matching word, else the service's first item. One item per service shows the range across services (a dry-cleaned
/// silk saree next to a washed shirt) instead of four shirts, which the service tiles above already price.
const _popularWords = <String, List<String>>{
  'wash-and-fold': ['shirt'],
  'dry-cleaning': ['silk', 'saree', 'suit'],
  'wash-and-iron': ['bedsheet', 'shirt'],
  'home-and-bulky': ['blanket', 'quilt'],
  'ironing': ['saree', 'shirt'],
};

/// Up to four items to show prices for, one from each service in the admin's order, each with its service.
List<(CatalogItemDto, CatalogCategoryDto)> _popularItems(List<CatalogCategoryDto> categories) {
  final picked = <(CatalogItemDto, CatalogCategoryDto)>[];
  for (final category in categories) {
    if (picked.length >= 4) break;
    if (category.items.isEmpty) continue;
    CatalogItemDto? match;
    for (final word in _popularWords[category.slug] ?? const <String>[]) {
      match = category.items.where((i) => i.name.toLowerCase().contains(word)).firstOrNull;
      if (match != null) break;
    }
    picked.add((match ?? category.items.first, category));
  }
  return picked;
}

/// The shirt in [category], or null.
CatalogItemDto? _shirtIn(CatalogCategoryDto? category) => category?.items
    .where((i) => i.name.toLowerCase().contains('shirt'))
    .firstOrNull;

/// The cheapest shirt outside laundry (ironing), or null.
CatalogItemDto? _ironingShirt(List<CatalogCategoryDto> categories) {
  final shirts = [
    for (final c in categories.where((c) => !isLaundry(c)))
      ...c.items.where((i) => i.name.toLowerCase().contains('shirt')),
  ]..sort((a, b) => a.effectivePricePaise.compareTo(b.effectivePricePaise));
  return shirts.firstOrNull;
}

class _PopularPrices extends ConsumerWidget {
  const _PopularPrices();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories =
        ref.watch(servicesProvider).value ?? const <CatalogCategoryDto>[];
    final items = _popularItems(categories);
    if (items.isEmpty) return const SizedBox.shrink();
    final c = context.colors;
    final t = context.text;
    return HomeSection(
      title: context.l10n.homeScreenPopularPrices,
      trailing: Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(IdRadius.sm),
          onTap: () => startBooking(context, ref),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    context.l10n.homeScreenFullRateCard,
                    style: t.body.copyWith(
                      color: c.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  LucideIcons.chevronRight,
                  size: IdSize.iconSm + 2,
                  color: c.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (n, (item, service)) in items.indexed) ...[
            if (n > 0) const SizedBox(width: IdSpace.s2),
            Expanded(
              child: Semantics(
                container: true,
                button: true,
                label:
                    '${item.name}, ${rupees(item.effectivePricePaise)}, ${service.name}', // l10n-ignore: comma list of server item name, price and service
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(IdRadius.sm),
                  onTap: () => startBooking(context, ref, service: service.slug),
                  child: Column(
                  children: [
                    _SoftCard(
                      padding: const EdgeInsets.symmetric(vertical: IdSpace.s3),
                      child: Center(
                        child: ItemPhoto(
                          name: item.name,
                          url: item.imageUrl,
                          size: 52,
                        ),
                      ),
                    ),
                    const SizedBox(height: IdSpace.s2),
                    Text(
                      item.name,
                      style: t.labelSm.copyWith(fontWeight: FontWeight.w700),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: rupees(item.effectivePricePaise)),
                          if (item.offerPricePaise != null &&
                              item.offerPricePaise! < item.pricePaise)
                            TextSpan(
                              text: ' ${rupees(item.pricePaise)}',
                              style: const TextStyle(
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                        ],
                      ),
                      style: t.caption.copyWith(color: c.textMuted),
                      textAlign: TextAlign.center,
                    ),
                    Text(
                      service.name,
                      style: t.caption.copyWith(
                        color: c.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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

/// "Doorstep pick-ups": a short promise with the pickup bag. Tapping it starts a booking.
class _DoorstepBanner extends ConsumerWidget {
  const _DoorstepBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    final shape = BorderRadius.circular(IdRadius.banner);
    return Semantics(
      button: true,
      label: context.l10n.homeScreenDoorstepSemantics,
      excludeSemantics: true,
      child: Material(
        color: c.royalDeeper,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: shape,
          side: BorderSide(color: c.mist, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => startBooking(context, ref),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 96),
            child: Padding(
              padding: const EdgeInsets.all(IdSpace.s4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.homeScreenDoorstepLaundry,
                          style: t.titleLg.copyWith(
                            color: c.sun,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: IdSpace.s1),
                        Text(
                          context.l10n.homeScreenPriceShownFirst,
                          style: t.title.copyWith(
                            color: Colors.white, // token-ignore: on royal-deeper, the same in both themes
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const ServiceArtImage(ServiceArt.pickupBag, size: 76),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Three steps, with the longer explanation one tap away.
class _HowItWorksCard extends ConsumerWidget {
  const _HowItWorksCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    Widget step(IconData icon, String label, Color bg) => Expanded(
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(icon, size: IdSize.iconMd, color: c.text),
          ),
          const SizedBox(height: IdSpace.s2),
          Text(
            label,
            style: t.labelSm.copyWith(fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
    return Semantics(
      button: true,
      hint: context.l10n.homeScreenOpensExplanation,
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(IdRadius.card),
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        child: InkWell(
          onTap: () => showHowItWorks(context, ref),
          child: Padding(
            padding: const EdgeInsets.all(IdSpace.s5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.l10n.homeScreenHowItWorks,
                        style: t.titleLg,
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      size: IdSize.iconSm,
                      color: c.textMuted,
                    ),
                  ],
                ),
                const SizedBox(height: IdSpace.s4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    step(
                      LucideIcons.smartphone,
                      context.l10n.homeScreenStepBook,
                      c.primarySoft,
                    ),
                    step(
                      LucideIcons.truck,
                      context.l10n.homeScreenStepPickUp,
                      context.foamTile,
                    ),
                    step(
                      LucideIcons.house,
                      context.l10n.homeScreenStepDelivered,
                      c.offerSoft,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TagLine extends StatelessWidget {
  const _TagLine();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final art = _footerArt.replaceAll(
      '#C9D8F2',
      '#${(context.isDark ? c.border : const Color(0xFFC9D8F2)).toARGB32().toRadixString(16).substring(2)}', // token-ignore: the footer art's own line colour
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 190),
      child: Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: SvgPicture.string(art, fit: BoxFit.cover),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 40, bottom: IdSpace.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '#FreshAtYourDoor', // l10n-ignore: brand hashtag, hidden from screen readers
                      style: t.headline.copyWith(
                        fontSize: 34, // token-ignore: the footer's watermark line
                        height: 1.05,
                        color: c.royal.withValues(alpha: 0.35),
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: IdSpace.s3),
                Row(
                  children: [
                    Icon(
                      LucideIcons.house,
                      size: IdSize.iconSm,
                      color: c.primary,
                    ),
                    const SizedBox(width: IdSpace.s2),
                    Expanded(
                      child: Text(
                        context.l10n.homeScreenMadeForHyderabad,
                        style: t.body.copyWith(color: c.textMuted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: IdSpace.s1),
                Row(
                  children: [
                    Icon(
                      LucideIcons.mapPin,
                      size: IdSize.iconSm,
                      color: c.primary,
                    ),
                    const SizedBox(width: IdSpace.s2),
                    Expanded(
                      child: Text(
                        context.l10n.homeScreenPickupsAroundLbNagar,
                        style: t.body.copyWith(color: c.textMuted),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Faint line drawings behind the footer: a shirt, a washer, a bag and a delivery bike on a dashed route.
const _footerArt =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 390 190" fill="none" stroke="#C9D8F2" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">' // l10n-ignore: SVG markup
    '<path d="M0 170c60-26 120 18 190-8s130-10 200-28" stroke-dasharray="5 6"/>'
    '<path d="M18 20l-16 10 6 12 10-3v32h26V39l10 3 6-12-16-10a12 12 0 0 1-26 0z"/>'
    '<rect x="296" y="14" width="54" height="64" rx="10"/><circle cx="323" cy="46" r="18"/><path d="M309 50c6-6 9 5 14 0s9 5 14 0"/>' // l10n-ignore: SVG markup
    '<path d="M250 60h40l-4-18c-2-7-7-9-15-9h-6c-8 0-13 4-13 11z"/>'
    '<circle cx="52" cy="150" r="11"/><circle cx="98" cy="150" r="11"/><path d="M52 150l14-26h20l10 26"/>' // l10n-ignore: SVG markup
    '<path d="M330 120h40v22h-40zM340 120v-10h20v10"/>'
    '</svg>';

/// The IronDost mark in a white circle: the Home header's leading avatar.
class _BrandAvatar extends StatelessWidget {
  const _BrandAvatar();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Container(
        width: 46,
        height: 46,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: c.surface,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: c.royal.withValues(alpha: 0.22),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Image.asset('assets/brand/irondost-mark.png'),
      ),
    );
  }
}

/// The 3D render for a Home service tile, falling back to the flat [ServiceArt] picture when there is none.
class _TileArt extends StatelessWidget {
  const _TileArt(this.art, {required this.size, this.render});

  final ServiceArt art;
  final double size;
  final String? render;

  static const _renders = {
    ServiceArt.laundry: 'assets/services/wash-and-iron-3d.png',
    ServiceArt.ironing: 'assets/services/ironing-3d.png',
    ServiceArt.saree: 'assets/services/saree-3d.png',
    ServiceArt.carpets: 'assets/services/carpets-3d.png',
    ServiceArt.dryClean: 'assets/services/dry-cleaning-3d.png',
    ServiceArt.washFold: 'assets/services/wash-and-fold-3d.png',
  };

  @override
  Widget build(BuildContext context) {
    final render = this.render ?? _renders[art];
    if (render == null) return ServiceArtImage(art, size: size);
    return ExcludeSemantics(
      child: Image.asset(
        render,
        width: size,
        height: size,
        fit: BoxFit.contain,
        cacheWidth: (size * 3).round(),
        errorBuilder: (_, _, _) => ServiceArtImage(art, size: size),
      ),
    );
  }
}
