import 'dart:async';

import '../../core/quantities.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../core/money.dart';
import '../../core/text_wrap.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/footer_inset.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/item_photo.dart';
import '../../design/widgets/item_stepper.dart';
import '../../design/widgets/screen_backdrop.dart';
import '../../design/widgets/surfaces.dart';
import '../../design/widgets/address_card.dart' show addressLabelText;
import '../../l10n/l10n.dart';
import '../addresses/addresses_controller.dart';
import '../addresses/addresses_screen.dart';
import '../catalogue/catalogue.dart';
import '../checkout/not_served.dart';
import '../orders/dues.dart';
import '../schedule/schedule.dart';
import '../schedule/schedule_screen.dart';
import '../catalogue/item_row.dart';
import 'basket.dart';
import 'promo_sheet.dart';
import 'quote.dart';
import '../referral/referral.dart';
import 'quote_bill.dart';

/// Booking, step 1 of 2: the items, a promo code, the pickup address, the pickup and delivery times, and the server's bill.
/// "Continue to checkout" is offered once the basket can be booked, the address is served and a time is chosen.
class BasketScreen extends ConsumerStatefulWidget {
  const BasketScreen({super.key});

  @override
  ConsumerState<BasketScreen> createState() => _BasketScreenState();
}

class _BasketScreenState extends ConsumerState<BasketScreen> {
  /// The "Pickup and delivery" section, so a tap on the waiting button can bring it into view.
  final _whenKey = GlobalKey();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Brings the times into view. The list builds only what is near the screen, so when the section has not been built yet
  /// (a long basket) the list is moved down a screen at a time until it is.
  Future<void> _showTimes() async {
    final reduce = MediaQuery.disableAnimationsOf(context);
    for (var i = 0; i < 20 && _whenKey.currentContext == null && _scroll.hasClients; i++) {
      final p = _scroll.position;
      if (p.pixels >= p.maxScrollExtent) break;
      _scroll.jumpTo((p.pixels + p.viewportDimension).clamp(0, p.maxScrollExtent));
      await WidgetsBinding.instance.endOfFrame;
    }
    final ctx = _whenKey.currentContext;
    if (!mounted || ctx == null || !ctx.mounted) return;
    await Scrollable.ensureVisible(
      ctx,
      duration: reduce ? Duration.zero : const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final basket = ref.watch(basketProvider);
    final quote = ref.watch(quoteProvider);
    final q = quote.value;
    final loading = quote.isLoading;
    final failed = quote.hasError && !loading;
    final address = ref.watch(selectedAddressProvider);
    // A booking the server refused for unpaid dues explains itself once; when they are paid the quote is asked again.
    ref
      ..listen(serverDuesBlockProvider, (prev, next) {
        if (prev == null && next != null && (ModalRoute.of(context)?.isCurrent ?? false)) unawaited(showDuesBlockedDialog(context, next));
      })
      ..listen(bookingBlockProvider, (prev, next) {
        if (prev != null && next == null) ref.invalidate(quoteProvider);
      });

    return ScreenBackdrop(
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: backdropAppBarFill(context),
        automaticallyImplyLeading: false,
        leading: Navigator.canPop(context) ? const BackButton() : null,
        centerTitle: false,
        toolbarHeight: 72,
        titleSpacing: Navigator.canPop(context) ? 0 : IdSpace.s5,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(context.l10n.basketScreenTitle, style: context.text.pageTitle),
            if (!basket.isEmpty) const BookingStepCaption(step: 1),
          ],
        ),
      ),
      body: basket.isEmpty
          ? const _EmptyBasket()
          : ListView(
              key: const Key('basket-list'),
              controller: _scroll,
              padding: FooterInset.padding(context),
              children: [
                _Items(basket: basket, quote: q),
                const SizedBox(height: IdSpace.s4),
                _PromoRow(code: basket.promoCode, quote: q, loading: loading),
                if (q?.minOrderShortfallPaise case final short?) ...[
                  const SizedBox(height: IdSpace.s4),
                  _MinOrderNotice(
                    shortfallPaise: short,
                    minOrderPaise: q!.subtotalPaise + short,
                  ),
                ],
                const SizedBox(height: IdSpace.s6),
                _PickupAddress(address: address),
                if (address != null && !address.serviceable) ...[
                  const SizedBox(height: IdSpace.s3),
                  NotServed(address: address),
                ],
                const SizedBox(height: IdSpace.s6),
                _KeepAlive(
                  child: Semantics(
                    key: _whenKey,
                    header: true,
                    child: Text(context.l10n.basketScreenWhen, style: context.text.titleLg),
                  ),
                ),
                const SizedBox(height: IdSpace.s3),
                const ScheduleSection(),
                const SizedBox(height: IdSpace.s6),
                if (failed)
                  QuoteFailureCard(onRetry: () => ref.invalidate(quoteProvider))
                else ...[
                  QuoteBill(quote: q, loading: loading, pieces: basket.count, referralCode: ref.watch(referralCodeProvider), referralRejection: ref.watch(referralRejectionProvider)),
                  if (q?.freeTravelShortfallPaise case final more?) ...[
                    const SizedBox(height: IdSpace.s3),
                    _FreeTravelHint(shortfallPaise: more, loading: loading),
                  ],
                  const SizedBox(height: IdSpace.s3),
                  Text(
                    context.l10n.basketScreenFinalAmountNote,
                    style: context.text.caption.copyWith(
                      color: context.colors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
      bottomNavigationBar: basket.isEmpty
          ? null
          : _Footer(quote: q, loading: loading, address: address, onNeedTime: _showTimes),
    ));
  }
}

/// Keeps its child built once the list has built it, so the basket can scroll back to it from anywhere.
class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});
  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// "Step 1 of 2" under a booking screen's title.
class BookingStepCaption extends StatelessWidget {
  const BookingStepCaption({super.key, required this.step});
  final int step;

  @override
  Widget build(BuildContext context) => Text(
    context.l10n.bookingStepOf(step, 2),
    style: context.text.caption.copyWith(color: context.colors.textMuted),
  );
}

/// Where the pickup partner comes: the chosen address with Change, or an Add address button when there is none.
class _PickupAddress extends StatelessWidget {
  const _PickupAddress({required this.address});
  final AddressDto? address;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final a = address;
    final Widget body;
    if (a == null) {
      body = Align(
        alignment: AlignmentDirectional.centerStart,
        child: IdButton.outline(
          label: context.l10n.homeScreenAddAddress,
          icon: LucideIcons.plus,
          onPressed: () => context.push(Routes.addresses),
        ),
      );
    } else {
      final change = Semantics(
        label: context.l10n.reviewRowChange(context.l10n.checkoutScreenPickupAddress.toLowerCase()),
        button: true,
        excludeSemantics: true,
        child: IdButton.text(
          label: context.l10n.checkoutScreenChange,
          onPressed: () => showAddressPicker(context),
        ),
      );
      final details = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(addressLabelText(context.l10n, a.label), style: t.title),
          Text(
            [
              a.formatted,
              if (a.landmark?.isNotEmpty ?? false) a.landmark!,
            ].join(' · '),
            style: t.body,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );
      body = LayoutBuilder(
        builder: (context, box) => box.maxWidth < 300 || MediaQuery.textScalerOf(context).scale(1) > 1.3
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [details, const SizedBox(height: IdSpace.s1), change],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Expanded(child: details), const SizedBox(width: IdSpace.s2), change],
              ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(context.l10n.checkoutScreenPickupAddress, style: t.titleLg),
        ),
        const SizedBox(height: IdSpace.s3),
        IdCard(
          padding: const EdgeInsets.symmetric(horizontal: IdSpace.s4, vertical: IdSpace.s3),
          child: body,
        ),
      ],
    );
  }
}

/// One calm line while the basket is under the free-travel amount. Basket only: checkout shows the charge, not the nudge.
class _FreeTravelHint extends StatelessWidget {
  const _FreeTravelHint({required this.shortfallPaise, required this.loading});

  final num shortfallPaise;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 150),
      opacity: loading ? 0.5 : 1,
      child: Text(
        keepLastWordsTogether(
          context.l10n.basketScreenFreeTravelHint(rupees(shortfallPaise)),
        ),
        style: context.text.body,
      ),
    );
  }
}

class _Line {
  const _Line({
    required this.id,
    required this.name,
    required this.unitPaise,
    required this.quantity,
    required this.unit,
    this.imageUrl,
  });
  final String id;
  final String name;

  /// The item's photo from the price list; null for items the price list no longer shows.
  final String? imageUrl;
  final num unitPaise;
  final int quantity;
  final ItemUnit unit;
}

class _Items extends ConsumerWidget {
  const _Items({required this.basket, required this.quote});

  final Basket basket;
  final QuoteDto? quote;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.text;
    final c = context.colors;
    final services =
        ref.watch(servicesProvider).value ?? const <CatalogCategoryDto>[];
    final quoted = {
      for (final l in quote?.lines ?? const <QuoteLineDto>[])
        l.catalogItemId: l,
    };

    _Line? lineFor(String id, CatalogItemDto? item) {
      final qty = basket.quantityOf(id);
      if (item != null) {
        return _Line(
          id: id,
          name: item.name,
          unit: item.unit,
          unitPaise: item.effectivePricePaise,
          quantity: qty,
          imageUrl: item.imageUrl,
        );
      }
      final line = quoted[id];
      return line == null
          ? null
          : _Line(
              id: id,
              name: line.name,
              unit: line.unit,
              unitPaise: line.unitPricePaise,
              quantity: qty,
            );
    }

    // Services in the admin's order, then anything the price list no longer shows (priced by the quote).
    final groups = <(String?, List<_Line>)>[];
    final placed = <String>{};
    for (final category in services) {
      final lines = [
        for (final item in category.items)
          if (basket.lines.containsKey(item.id)) ?lineFor(item.id, item),
      ];
      placed.addAll(lines.map((l) => l.id));
      if (lines.isNotEmpty) groups.add((category.name, lines));
    }
    final rest = [
      for (final id in basket.lines.keys.where((id) => !placed.contains(id)))
        ?lineFor(id, null),
    ];
    if (rest.isNotEmpty) groups.add((null, rest));

    return IdCard(
      padding: const EdgeInsets.symmetric(horizontal: IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (name, lines) in groups) ...[
            Padding(
              padding: const EdgeInsets.only(
                top: IdSpace.s3,
                bottom: IdSpace.s1,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (name != null)
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(name, style: t.title),
                      ),
                    )
                  else
                    const Spacer(),
                  const SizedBox(width: IdSpace.s2),
                  Flexible(child: Text(
                    quantitySummary(lines.map((l) => (l.unit, l.quantity))),
                    style: t.caption.copyWith(color: c.textMuted), textAlign: TextAlign.end,
                  )),
                ],
              ),
            ),
            for (final (i, line) in lines.indexed) ...[
              if (i > 0) const Divider(height: 1),
              _BasketRow(line: line),
            ],
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: IdButton.text(
              label: context.l10n.basketScreenAddMoreItems,
              icon: LucideIcons.plus,
              onPressed: () =>
                  context.canPop() ? context.pop() : context.push(Routes.book),
            ),
          ),
        ],
      ),
    );
  }

}

class _BasketRow extends ConsumerWidget {
  const _BasketRow({required this.line});
  final _Line line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    // Name, rate and line total stacked on the left; the stepper on the right, in one row (as in the catalogue).
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(line.name, style: t.title),
        Text(
          '${rupees(line.unitPaise)} ${unitRateLabel(line.unit)}',
          style: t.caption.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: IdSpace.s1),
        Text(
          rupees(line.unitPaise * line.quantity),
          style: t.label.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
    final stepper = ItemStepper(
      name: line.name,
      quantity: line.quantity,
      showAddWhenEmpty: false,
      canAdd: line.quantity < BasketController.maxPerItem,
      onAdd: () => addToBasket(context, ref, line.id),
      onRemove: () {
        final basket = ref.read(basketProvider.notifier)..remove(line.id);
        if (line.quantity == 1) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(context.l10n.basketScreenRemoved(line.name)),
                action: SnackBarAction(
                  label: context.l10n.basketScreenUndo,
                  onPressed: () => basket.add(line.id),
                ),
              ),
            );
        }
      },
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: IdSpace.s4),
      child: LayoutBuilder(
        builder: (context, box) {
          // With large text or a narrow screen the stepper no longer fits beside the name: it goes below, at the right.
          if (box.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(1) > 1.3) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ItemPhoto(name: line.name, url: line.imageUrl, size: 52),
                    const SizedBox(width: IdSpace.s3),
                    Expanded(child: details),
                  ],
                ),
                const SizedBox(height: IdSpace.s2),
                Align(alignment: Alignment.centerRight, child: stepper),
              ],
            );
          }
          return Row(
            children: [
              ItemPhoto(name: line.name, url: line.imageUrl, size: 52),
              const SizedBox(width: IdSpace.s3),
              Expanded(child: details),
              const SizedBox(width: IdSpace.s3),
              stepper,
            ],
          );
        },
      ),
    );
  }
}

/// "Apply a promo code", or the applied code with what the server made of it.
class _PromoRow extends ConsumerWidget {
  const _PromoRow({
    required this.code,
    required this.quote,
    required this.loading,
  });

  final String? code;
  final QuoteDto? quote;
  final bool loading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    void open() => showPromoSheet(context);

    if (code == null) {
      return IdCard(
        onTap: open,
        padding: const EdgeInsets.symmetric(
          horizontal: IdSpace.s5,
          vertical: 14,
        ),
        child: Semantics(
          button: true,
          label: context.l10n.basketScreenApplyPromo,
          excludeSemantics: true,
          child: Row(
            children: [
              Icon(LucideIcons.badgePercent, size: IdSize.iconMd, color: c.textMuted),
              const SizedBox(width: IdSpace.s3),
              Expanded(child: Text(context.l10n.basketScreenApplyPromo, style: t.title)),
              Icon(
                LucideIcons.chevronRight,
                size: IdSize.iconSm,
                color: c.textMuted,
              ),
            ],
          ),
        ),
      );
    }

    final error = loading
        ? null
        : promoErrorText(
            quote?.promoError,
            shortfallPaise: quote?.promoShortfallPaise,
          );
    final applied =
        !loading &&
        quote != null &&
        quote!.promoCode == code &&
        quote!.promoError == null;

    if (error != null) {
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: IdSpace.s5,
          vertical: 14,
        ),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(IdRadius.lg),
          border: Border.all(color: c.danger, width: 2),
        ),
        child: Semantics(
          liveRegion: true,
          child: Row(
            children: [
              _Tile(LucideIcons.badgePercent, c.dangerSoft, c.danger),
              const SizedBox(width: IdSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(code!, style: t.orderId),
                    Text(error, style: t.caption.copyWith(color: c.danger)),
                  ],
                ),
              ),
              IdButton.text(label: context.l10n.basketScreenChange, onPressed: open),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: IdSpace.s3),
      decoration: BoxDecoration(
        color: c.successSoft,
        borderRadius: BorderRadius.circular(IdRadius.md),
      ),
      child: Semantics(
        liveRegion: true,
        child: Row(
          children: [
            Icon(
              LucideIcons.badgePercent,
              size: IdSize.iconMd,
              color: c.success,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: _withBold(
                    applied
                        ? context.l10n.basketScreenPromoApplied(_mark, rupees(quote!.discountPaise))
                        : context.l10n.basketScreenPromoChecking(_mark),
                    code!,
                    t.body.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                style: t.body,
              ),
            ),
            IdButton.text(label: context.l10n.basketScreenChange, onPressed: open),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.icon, this.bg, this.fg);
  final IconData icon;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(IdRadius.sm),
    ),
    child: Icon(icon, size: IdSize.iconMd, color: fg),
  );
}

class _MinOrderNotice extends StatelessWidget {
  const _MinOrderNotice({
    required this.shortfallPaise,
    required this.minOrderPaise,
  });
  final num shortfallPaise;
  final num minOrderPaise;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: IdSpace.s3,
        ),
        decoration: BoxDecoration(
          color: c.warningSoft,
          borderRadius: BorderRadius.circular(IdRadius.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              LucideIcons.circleAlert,
              size: IdSize.iconMd,
              color: c.warning,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: _withBold(
                    context.l10n.basketScreenMinOrder(_mark, rupees(minOrderPaise)),
                    rupees(shortfallPaise),
                    const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                style: t.body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _Footer extends ConsumerWidget {
  const _Footer({required this.quote, required this.loading, required this.address, required this.onNeedTime});

  final QuoteDto? quote;
  final bool loading;
  final AddressDto? address;

  /// The button was tapped while no time is chosen: scroll the times into view.
  final VoidCallback onNeedTime;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    final q = quote;
    final short = q?.minOrderShortfallPaise;
    final timeChosen = ref.watch(scheduleProvider.select((s) => s.value?.isComplete ?? false));
    // With large text the total and the button no longer fit side by side: the button goes below,
    // full width (the same rule as the catalogue's cart bar).
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final block = ref.watch(bookingBlockProvider);
    final IdButton button;
    var waitingForTime = false;
    if (short != null && !loading) {
      button = IdButton(
        label: context.l10n.basketScreenAddMore(rupees(short)),
        expand: stacked,
        onPressed: () =>
            context.canPop() ? context.pop() : context.push(Routes.book),
      );
    } else {
      final ready = block == null && q != null && q.canPlaceOrder && !loading && address != null && address!.serviceable;
      waitingForTime = ready && !timeChosen;
      button = IdButton(
        label: context.l10n.basketScreenContinueCheckout,
        expand: stacked,
        // Dimmed until a time is chosen; a tap on it then brings the times into view (see the wrapper below).
        onPressed: ready && timeChosen ? () => context.push(Routes.checkout) : null,
      );
    }
    final tappable = waitingForTime
        ? GestureDetector(behavior: HitTestBehavior.opaque, onTap: onNeedTime, child: button)
        : button;
    // Always shown, so the button does not change width while a new price is on its way: the last
    // total stays, muted, until the server answers.
    final total = q == null ? '—' : rupees(q.totalPaise);
    final summary = Semantics(
      label: q == null ? context.l10n.basketScreenTotalUnknown : context.l10n.basketScreenTotalSemantics(total),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(context.l10n.basketScreenTotal, style: t.label.copyWith(color: c.textMuted)),
          Text(
            total,
            style: t.titleLg.copyWith(
              color: loading ? c.textMuted : null,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            IdSpace.s5,
            IdSpace.s3,
            IdSpace.s5,
            IdSpace.s3,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (block != null) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(
                    context.l10n.duesBlockBody(rupees(block.duePaise), block.orderNumber),
                    key: const Key('basket-dues-block'),
                    style: t.caption.copyWith(color: c.warning),
                  ),
                ),
                IdButton.text(label: context.l10n.duesBannerPayNow, onPressed: () => payDueOrder(context, block.orderId)),
                const SizedBox(height: IdSpace.s2),
              ],
              if (waitingForTime) ...[
                Text(
                  context.l10n.basketScreenPickTimeHint,
                  style: t.caption.copyWith(color: c.textMuted),
                ),
                const SizedBox(height: IdSpace.s2),
              ],
              if (stacked)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [summary, const SizedBox(height: IdSpace.s2), tappable],
                )
              else
                Row(
                  // The button may shrink and wrap its label (long in Telugu); otherwise it keeps its own width,
                  // at the right.
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: summary),
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.only(left: IdSpace.s3),
                        child: tappable,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyBasket extends StatelessWidget {
  const _EmptyBasket();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(IdSpace.s6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 72,
                height: 72,
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: c.surfaceSoft,
                        shape: BoxShape.circle,
                      ),
                      child: ExcludeSemantics(
                        child: Icon(
                          LucideIcons.shoppingBag,
                          size: 32,
                          color: c.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: IdSpace.s4),
              Semantics(
                header: true,
                child: Text(
                  context.l10n.basketScreenEmptyTitle,
                  style: t.titleLg,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: IdSpace.s2),
              Text(
                context.l10n.basketScreenEmptyBody,
                style: t.bodyLg.copyWith(color: c.textMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: IdSpace.s4),
              IdButton(
                label: context.l10n.basketScreenChooseItems,
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.push(Routes.book),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Stands in for the part of a message that is drawn in bold, so the translation decides where it goes.
const _mark = '\u{E000}';

/// [message] (holding [_mark] once) as spans, with [bold] in [style] where the mark is.
List<TextSpan> _withBold(String message, String bold, TextStyle style) {
  final i = message.indexOf(_mark);
  if (i < 0) return [TextSpan(text: message)];
  return [
    if (i > 0) TextSpan(text: message.substring(0, i)),
    TextSpan(text: bold, style: style),
    if (i + _mark.length < message.length) TextSpan(text: message.substring(i + _mark.length)),
  ];
}
