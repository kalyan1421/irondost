import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import '../../design/widgets/id_sheet.dart';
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
import '../orders/dues.dart';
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
              ref.invalidate(duesProvider);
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
                // Money still owed after delivery: Pay now opens the payment for that order.
                const DuesBanner(bottomGap: homeSectionGap),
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
                const _Spaced(_PromiseCard()),
                const _Spaced(_SignOff()),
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

/// One compact amber banner for a saved address we don't serve yet: what is wrong, and the two ways out. "Tell me when
/// you're here" and its consent text open in a sheet, so the services stay near the top of Home.
class _OutOfArea extends StatelessWidget {
  const _OutOfArea(this.address);
  final AddressDto address;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final place = address.area ?? address.city;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        IdSpace.s4,
        IdSpace.s3,
        IdSpace.s2,
        IdSpace.s1,
      ),
      decoration: BoxDecoration(
        color: c.warningSoft,
        borderRadius: BorderRadius.circular(IdRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  LucideIcons.mapPinOff,
                  size: IdSize.iconMd,
                  color: c.warning,
                ),
              ),
              const SizedBox(width: IdSpace.s3),
              Expanded(
                child: Text(
                  context.l10n.homeScreenNotInAreaYet(place),
                  style: t.body.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          // The two links sit a clear gap apart, so they never read as one sentence.
          Wrap(
            spacing: IdSpace.s5,
            children: [
              IdButton.text(
                label: context.l10n.homeScreenChangeAddress,
                onPressed: () => showAddressPicker(context),
              ),
              IdButton.text(
                label: context.l10n.tellMeCardTellMe,
                onPressed: () => showIdSheet<void>(
                  context,
                  builder: (_) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.l10n.homeScreenNotInAreaYet(place),
                        style: t.title,
                      ),
                      const SizedBox(height: IdSpace.s4),
                      TellMeWhenHere(addressId: address.id, place: place),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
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
                  child: IdButton.text(
                    label: pickupLate
                        ? context.l10n.homeScreenPickNewTime
                        : context.l10n.homeScreenTrack,
                    onPressed: () =>
                        context.push(Routes.order(order.id), extra: order),
                  ),
                ),
              ],
            ),
            if (deliveryCodeOf(order) case final code?)
              Padding(
                padding: const EdgeInsets.only(
                  top: IdSpace.s2,
                  right: IdSpace.s2,
                ),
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

/// A quiet 1px border that turns primary while pressed or focused, like a field.
class _SearchPillState extends ConsumerState<_SearchPill> {
  bool _active = false;

  void _set(bool v) {
    if (v != _active) setState(() => _active = v);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const radius = 22.0;
    return Semantics(
      button: true,
      label: context.l10n.homeScreenSearchSemantics,
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(
            color: _active ? c.primary : c.border,
            width: _active ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => startBooking(context, ref, search: true),
          onHighlightChanged: _set,
          onFocusChange: _set,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 54),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: IdSpace.s4),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.search,
                    size: IdSize.iconMd,
                    color: c.textMuted,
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
                                  borderRadius: BorderRadius.circular(
                                    IdRadius.sm,
                                  ),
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
                                                  BorderRadius.circular(
                                                    IdRadius.sm,
                                                  ),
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

/// The Home service tiles. Dry Cleaning and Wash & Iron lead (5 Dec 2026), the two tall tiles on the first row;
/// Wash & Fold and Ironing sit under them, and a wide tile below opens blankets, quilts and curtains.
class _ServiceTiles extends ConsumerWidget {
  const _ServiceTiles();

  /// One picture size per row, so every picture breaks out of its card by the same amount.
  static const double _tallArt = 104;
  static const double _shortArt = 84;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories =
        ref.watch(servicesProvider).value ?? const <CatalogCategoryDto>[];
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
                    art: ServiceArt.dryClean,
                    renders: const [
                      'assets/services/saree-3d.png',
                      'assets/services/dry-cleaning-3d.png',
                    ],
                    eyebrow: l.homeScreenSareesSuits,
                    title: l.homeScreenDryCleaning,
                    detail:
                        priced(_cheapestIn(dryClean), l.homeScreenFromPrice) ??
                        l.homeScreenBackInDays(_days(dryClean)),
                    minHeight: 196,
                    artSize: _tallArt,
                    onTap: () => open(dryClean, 'dry'),
                  ),
                  const SizedBox(height: _innerGap),
                  _Tile(
                    art: ServiceArt.washFold,
                    render: 'assets/services/wash-and-fold-3d.png',
                    eyebrow: l.homeScreenEverydayClothes,
                    title: l.homeScreenWashFold,
                    detail:
                        priced(_cheapestIn(washFold), l.homeScreenFromPrice) ??
                        l.homeScreenWashedFolded,
                    minHeight: 140,
                    artSize: _shortArt,
                    onTap: () => open(washFold, 'fold'),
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
                    art: ServiceArt.laundry,
                    render: 'assets/services/wash-and-iron-3d.png',
                    eyebrow: l.homeScreenShirtsKurtas,
                    title: l.homeScreenWashIron,
                    detail:
                        priced(_cheapestIn(washIron), l.homeScreenFromPrice) ??
                        l.homeScreenWashIronFold,
                    minHeight: 196,
                    artSize: _tallArt,
                    onTap: () => open(washIron, 'wash'),
                  ),
                  const SizedBox(height: _innerGap),
                  _Tile(
                    art: ServiceArt.ironing,
                    eyebrow: l.homeScreenShirtsSarees,
                    title: l.homeScreenIroning,
                    detail:
                        priced(_cheapestIn(ironing), l.homeScreenFromPrice) ??
                        l.homeScreenShirtsTrousers,
                    minHeight: 140,
                    artSize: _shortArt,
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
    this.renders = const [],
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

  /// Several renders drawn overlapping (back to front); wins over [render].
  final List<String> renders;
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
              child: _TileArt(
                art,
                size: artSize,
                render: render,
                renders: renders,
              ),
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
List<(CatalogItemDto, CatalogCategoryDto)> _popularItems(
  List<CatalogCategoryDto> categories,
) {
  final picked = <(CatalogItemDto, CatalogCategoryDto)>[];
  for (final category in categories) {
    if (picked.length >= 4) break;
    if (category.items.isEmpty) continue;
    CatalogItemDto? match;
    for (final word in _popularWords[category.slug] ?? const <String>[]) {
      match = category.items
          .where((i) => i.name.toLowerCase().contains(word))
          .firstOrNull;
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
                      color: c.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  LucideIcons.chevronRight,
                  size: IdSize.iconSm + 2,
                  color: c.primary,
                ),
              ],
            ),
          ),
        ),
      ),
      // One height for every card, so a name that wraps to two lines does not push its price below the others.
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    onTap: () =>
                        startBooking(context, ref, service: service.slug),
                    child: Column(
                      children: [
                        _SoftCard(
                          padding: const EdgeInsets.symmetric(
                            vertical: IdSpace.s3,
                          ),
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
                          // "Shirt / T-shirt / Kurta" → "Shirt": a short name never breaks mid-word.
                          item.name.split(' / ').first.trim(),
                          style: t.labelSm.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const Spacer(),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: rupees(item.effectivePricePaise)),
                              if (item.offerPricePaise != null &&
                                  item.offerPricePaise! < item.pricePaise)
                                TextSpan(
                                  text: ' ${rupees(item.pricePaise)}',
                                  style: TextStyle(
                                    decoration: TextDecoration.lineThrough,
                                    color: c.textMuted,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                            ],
                          ),
                          // The price is what this row is for: it reads first, darker and heavier than the service under it.
                          style: t.labelSm.copyWith(
                            color: c.text,
                            fontWeight: FontWeight.w700,
                          ),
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
      ),
    );
  }
}

/// The Home promise: "Doorstep laundry, price shown first", the three steps drawn as a route, and two ways on.
class _PromiseCard extends ConsumerWidget {
  const _PromiseCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    final l = context.l10n;
    // Booking from an address we don't serve only leads to a dead end; the banner at the top says what to do instead.
    final address = ref.watch(selectedAddressProvider);
    final canBook = address == null || address.serviceable;
    const onDark =
        Colors.white; // token-ignore: on royal-deeper, the same in both themes
    Widget stop(int n, IconData icon, String label) => Expanded(
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.royalDeeper,
              shape: BoxShape.circle,
              border: Border.all(
                color: onDark.withValues(alpha: 0.6),
                width: 2,
              ),
            ),
            child: Text(
              '$n',
              style: t.labelSm.copyWith(
                color: onDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: IdSpace.s2),
          Icon(icon, size: IdSize.iconSm, color: onDark),
          const SizedBox(height: IdSpace.s1),
          Text(
            label,
            style: t.labelSm.copyWith(
              color: onDark,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.royalDeeper,
        borderRadius: BorderRadius.circular(IdRadius.banner),
        boxShadow: context.shadows.soft,
      ),
      child: Padding(
        padding: const EdgeInsets.all(IdSpace.s5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.homeScreenDoorstepLaundry,
              style: t.titleLg.copyWith(
                color: onDark,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: IdSpace.s1),
            Text(
              l.homeScreenPriceShownFirst,
              style: t.title.copyWith(color: onDark),
            ),
            const SizedBox(height: IdSpace.s5),
            Semantics(
              container: true,
              label:
                  '1, ${l.homeScreenStepBook}. 2, ${l.homeScreenStepPickUp}. 3, ${l.homeScreenStepDelivered}', // l10n-ignore: numbered list of existing step labels
              excludeSemantics: true,
              child: Stack(
                children: [
                  // The dashed line runs through the circle centres: from the middle of the first stop to the last.
                  Positioned.fill(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: FractionallySizedBox(
                        widthFactor: 2 / 3,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 17),
                          child: SizedBox(
                            height: 2,
                            width: double.infinity,
                            child: CustomPaint(
                              painter: _DashedLinePainter(
                                onDark.withValues(alpha: 0.35),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      stop(1, LucideIcons.smartphone, l.homeScreenStepBook),
                      stop(2, LucideIcons.truck, l.homeScreenStepPickUp),
                      stop(3, LucideIcons.house, l.homeScreenStepDelivered),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: IdSpace.s5),
            // Wraps onto two lines when the words are long (Telugu, large text) instead of overflowing.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: IdSpace.s3,
              runSpacing: IdSpace.s2,
              children: [
                Semantics(
                  button: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(IdRadius.sm),
                    onTap: () => showHowItWorks(context, ref),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: IdSize.touchTarget,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              l.homeScreenHowItWorks,
                              style: t.body.copyWith(
                                color: onDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Icon(
                            LucideIcons.chevronRight,
                            size: IdSize.iconSm,
                            color: onDark,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (canBook)
                  Semantics(
                    button: true,
                    child: Material(
                      // White on the deep royal card, so yellow stays for warnings and nothing else.
                      color: onDark,
                      borderRadius: BorderRadius.circular(IdRadius.full),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => startBooking(context, ref),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: IdSize.touchTarget,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: IdSpace.s5,
                            ),
                            child: Center(
                              widthFactor: 1,
                              child: Text(
                                l.homeScreenBookPickup,
                                style: t.label.copyWith(
                                  color: c.royalDeeper,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A horizontal dashed line, 5 on and 5 off.
class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.butt;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += 10) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + 5, size.width), y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter old) => old.color != color;
}

/// The calm end of Home: the wordmark, where we work, and the brand hashtag.
class _SignOff extends StatelessWidget {
  const _SignOff();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: IdSpace.s6, bottom: IdSpace.s4),
      child: Column(
        children: [
          ExcludeSemantics(
            child: Opacity(
              opacity: 0.6,
              child: Image.asset(
                context.isDark
                    ? 'assets/brand/irondost-wordmark-reverse.png'
                    : 'assets/brand/irondost-wordmark.png',
                height: 20,
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(height: IdSpace.s3),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.mapPin, size: IdSize.iconSm, color: c.textMuted),
              const SizedBox(width: IdSpace.s2),
              Flexible(
                child: Text(
                  '${l.homeScreenMadeForHyderabad} · ${l.homeScreenPickupsAroundLbNagar}', // l10n-ignore: joins two translated lines
                  style: t.body.copyWith(color: c.textMuted),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
          const SizedBox(height: IdSpace.s3),
          ExcludeSemantics(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.primarySoft,
                borderRadius: BorderRadius.circular(IdRadius.full),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 6,
                  horizontal: 12,
                ),
                child: Text(
                  '#FreshAtYourDoor', // l10n-ignore: brand hashtag, hidden from screen readers
                  style: t.labelSm.copyWith(
                    color: c.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The IronDost mark in a surface-coloured circle: the Home header's leading avatar.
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
        // The mark is mostly white: on the dark header it glares, so dark mode draws it a little softer.
        child: Opacity(
          opacity: context.isDark ? _darkMarkOpacity : 1,
          child: Image.asset('assets/brand/irondost-mark.png'),
        ),
      ),
    );
  }

  static const _darkMarkOpacity = 0.9;
}

/// The 3D render for a Home service tile, falling back to the flat [ServiceArt] picture when there is none. Two
/// [renders] draw as a pair: the first sits behind and to the left, the second in front, overlapping by a third.
class _TileArt extends StatelessWidget {
  const _TileArt(
    this.art, {
    required this.size,
    this.render,
    this.renders = const [],
  });

  final ServiceArt art;
  final double size;
  final String? render;
  final List<String> renders;

  static const _renders = {
    ServiceArt.laundry: 'assets/services/wash-and-iron-3d.png',
    ServiceArt.ironing: 'assets/services/ironing-3d.png',
    ServiceArt.saree: 'assets/services/saree-3d.png',
    ServiceArt.carpets: 'assets/services/carpets-3d.png',
    ServiceArt.dryClean: 'assets/services/dry-cleaning-3d.png',
    ServiceArt.washFold: 'assets/services/wash-and-fold-3d.png',
  };

  Widget _image(String asset, double side) => Image.asset(
    asset,
    width: side,
    height: side,
    fit: BoxFit.contain,
    cacheWidth: (side * 3).round(),
    errorBuilder: (_, _, _) => ServiceArtImage(art, size: side),
  );

  @override
  Widget build(BuildContext context) {
    if (renders.length == 2) {
      final back = size * 0.9;
      return ExcludeSemantics(
        child: SizedBox(
          width: size + back * 2 / 3,
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(left: 0, bottom: 0, child: _image(renders[0], back)),
              Positioned(right: 0, bottom: 0, child: _image(renders[1], size)),
            ],
          ),
        ),
      );
    }
    final render = this.render ?? _renders[art];
    if (render == null) return ServiceArtImage(art, size: size);
    return ExcludeSemantics(child: _image(render, size));
  }
}
