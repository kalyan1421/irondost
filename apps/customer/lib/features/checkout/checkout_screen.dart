import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../core/money.dart';
import '../../core/phone.dart';
import '../../core/slots.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/address_card.dart' show addressLabelText;
import '../../design/widgets/footer_inset.dart';
import '../../design/widgets/alert_sheet.dart';
import '../../design/widgets/choice_card.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/id_text_field.dart';
import '../../design/widgets/state_view.dart';
import '../../design/widgets/surfaces.dart';
import '../../design/widgets/review_row.dart';
import '../../l10n/l10n.dart';
import '../schedule/schedule_screen.dart';
import '../addresses/addresses_controller.dart';
import '../auth/session.dart';
import '../addresses/addresses_screen.dart';
import '../basket/basket.dart';
import '../basket/quote.dart';
import '../basket/quote_bill.dart';
import '../payment/payment_flow.dart';
import '../referral/referral.dart';
import '../schedule/schedule.dart';
import 'care_note.dart';
import 'care_note_section.dart';
import 'checkout.dart';

/// Checkout: where from, when, how to pay, and the bill. One tap places the order; online payment
/// then opens Razorpay, cash on delivery goes straight to the confirmation.
class CheckoutScreen extends ConsumerWidget {
  const CheckoutScreen({super.key});

  /// A customer who signed in with Google has no number yet. The pickup partner calls it, so ask for it now (typed, no SMS
  /// code) and carry on with the order once it is saved.
  static Future<bool> _hasPhone(BuildContext context, WidgetRef ref) async {
    final session = ref.read(sessionProvider).value;
    if (session is SignedIn && !session.profile.hasPhone) {
      return await context.push<bool>(Routes.addPhone) ?? false;
    }
    return true;
  }

  Future<void> _place(
    BuildContext context,
    WidgetRef ref,
    Schedule schedule,
    AddressDto address,
  ) async {
    if (!await _hasPhone(context, ref) || !context.mounted) return;
    final order = await ref
        .read(checkoutProvider.notifier)
        .place(schedule: schedule, address: address);
    if (order == null || !context.mounted) return;
    await continueAfterPlacing(context, ref, order);
  }

  /// Explains what went wrong and sends the customer where it can be fixed.
  Future<void> _explain(
    BuildContext context,
    WidgetRef ref,
    CheckoutProblem problem,
  ) async {
    // Offline and unexpected failures stay as the line above the button until the next attempt.
    if (problem != CheckoutProblem.offline &&
        problem != CheckoutProblem.failed) {
      ref.read(checkoutProvider.notifier).dismissProblem();
    }
    switch (problem) {
      case CheckoutProblem.slotClosed:
        final change = await showIdAlert(
          context,
          icon: LucideIcons.clock,
          title: context.l10n.checkoutScreenSlotClosedTitle,
          body: context.l10n.checkoutScreenSlotClosedBody,
          primaryLabel: context.l10n.checkoutScreenPickAnotherTime,
          secondaryLabel: context.l10n.commonClose,
        );
        if (change == true && context.mounted) context.pop();
      case CheckoutProblem.slotFull:
        final change = await showIdAlert(
          context,
          icon: LucideIcons.calendarX,
          title: context.l10n.checkoutScreenSlotFullTitle,
          body: context.l10n.checkoutScreenSlotFullBody,
          primaryLabel: context.l10n.checkoutScreenPickAnotherTime,
          secondaryLabel: context.l10n.commonClose,
        );
        if (change == true && context.mounted) context.pop();
      case CheckoutProblem.notServiceable:
        final address = ref.read(selectedAddressProvider);
        final change = await showIdAlert(
          context,
          icon: LucideIcons.mapPinOff,
          title: switch (address?.area ?? address?.city) {
            final area? => context.l10n.checkoutScreenNotServedTitle(area),
            null => context.l10n.checkoutScreenNotServedTitleNoArea,
          },
          body: context.l10n.checkoutScreenNotServedBody,
          primaryLabel: context.l10n.checkoutScreenChooseAnotherAddress,
          secondaryLabel: context.l10n.commonClose,
        );
        if (change == true && context.mounted) await showAddressPicker(context);
      case CheckoutProblem.itemsChanged:
        await showIdAlert(
          context,
          icon: LucideIcons.shirt,
          title: context.l10n.checkoutScreenItemsGoneTitle,
          body: context.l10n.checkoutScreenItemsGoneBody,
          primaryLabel: context.l10n.checkoutScreenReviewBasket,
        );
        if (context.mounted) {
          context.pop();
          context.pop();
        }
      case CheckoutProblem.basketChanged:
        await showIdAlert(
          context,
          icon: LucideIcons.badgePercent,
          title: context.l10n.checkoutScreenBasketChangedTitle,
          body: context.l10n.checkoutScreenBasketChangedBody,
          primaryLabel: context.l10n.checkoutScreenReviewBasket,
        );
        if (context.mounted) {
          context.pop();
          context.pop();
        }
      case CheckoutProblem.paused:
        await showIdAlert(
          context,
          icon: LucideIcons.circleAlert,
          title: context.l10n.checkoutScreenPausedTitle,
          body: context.l10n.checkoutScreenPausedBody,
          primaryLabel: context.l10n.commonOk,
          tone: StateTone.danger,
        );
      case CheckoutProblem.phoneRequired:
        // The app thought a number was on file but the server has none: ask for it, then the customer taps Place order again.
        await context.push<bool>(Routes.addPhone);
      case CheckoutProblem.photosRefused:
        await showIdAlert(
          context,
          icon: LucideIcons.imageOff,
          title: context.l10n.checkoutScreenPhotosRefusedTitle,
          body: context.l10n.checkoutScreenPhotosRefusedBody,
          primaryLabel: context.l10n.commonOk,
        );
      case CheckoutProblem.offline || CheckoutProblem.failed:
        // Shown inline above the button; nothing to ask.
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(checkoutProvider.select((s) => s.problem), (prev, next) {
      if (next != null && next != prev) _explain(context, ref, next);
    });

    final basket = ref.watch(basketProvider);
    final schedule = ref.watch(scheduleProvider).value;
    final address = ref.watch(selectedAddressProvider);
    final quote = ref.watch(quoteProvider);
    final checkout = ref.watch(checkoutProvider);
    final q = quote.value;
    final quoting = quote.isLoading;

    final appBar = AppBar(
      leading: BackButton(
        onPressed: () =>
            context.canPop() ? context.pop() : context.go(Routes.home),
      ),
      title: Text(context.l10n.checkoutScreenTitle, style: context.text.titleLg),
    );

    if (basket.isEmpty && !checkout.placing) {
      return Scaffold(
        appBar: appBar,
        body: StateView(
          icon: LucideIcons.shoppingBag,
          title: context.l10n.checkoutScreenEmptyTitle,
          body: context.l10n.checkoutScreenEmptyBody,
          primary: IdButton(
            label: context.l10n.checkoutScreenChooseItems,
            onPressed: () => context.go(Routes.book),
          ),
        ),
      );
    }
    if (schedule == null || !schedule.isComplete || address == null) {
      return Scaffold(
        appBar: appBar,
        body: StateView(
          icon: LucideIcons.clock,
          title: context.l10n.checkoutScreenNoScheduleTitle,
          body: context.l10n.checkoutScreenNoScheduleBody,
          primary: IdButton(
            label: context.l10n.checkoutScreenChoosePickupTime,
            onPressed: () =>
                context.canPop() ? context.pop() : context.go(Routes.home),
          ),
        ),
      );
    }

    final servable = address.serviceable;
    final total = q?.totalPaise;
    final canPlace =
        servable &&
        q != null &&
        q.canPlaceOrder &&
        !quoting &&
        !checkout.placing &&
        // A care photo still on its way, or waiting for a retry, would be left off the order.
        !ref.watch(careNoteProvider.select((s) => s.busy));
    final online = checkout.method == PaymentMethod.online;

    return Scaffold(
      appBar: appBar,
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: FooterInset.padding(context),
        children: [
          Semantics(
            header: true,
            child: Text(context.l10n.checkoutScreenEstimate, style: context.text.titleLg),
          ),
          if (quote.hasError && !quoting)
            _QuoteFailure(onRetry: () => ref.invalidate(quoteProvider))
          else
            QuoteBill(quote: q, loading: quoting, pieces: basket.count, referralCode: ref.watch(referralCodeProvider), referralRejection: ref.watch(referralRejectionProvider)),
          Text(
            context.l10n.checkoutScreenFinalCountNote,
            style: context.text.caption.copyWith(
              color: context.colors.textMuted,
            ),
          ),
          const SizedBox(height: IdSpace.s6),
          const _ContactNumber(),
          _Where(address: address, schedule: schedule),
          if (!servable) ...[
            const SizedBox(height: IdSpace.s3),
            _NotServed(address: address),
          ],
          const SizedBox(height: IdSpace.s6),
          const CareNoteSection(),
          const SizedBox(height: IdSpace.s6),
          const _Note(),
        ],
      ),
      bottomNavigationBar: _Footer(
        online: online,
        totalPaise: total,
        placing: checkout.placing,
        enabled: canPlace,
        offline: checkout.problem == CheckoutProblem.offline,
        failed: checkout.problem == CheckoutProblem.failed,
        onChooseMethod: ref.read(checkoutProvider.notifier).chooseMethod,
        onPlace: () => _place(context, ref, schedule, address),
      ),
    );
  }
}

class _ContactNumber extends ConsumerWidget {
  const _ContactNumber();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = switch (ref.watch(sessionProvider).value) {
      SignedIn(:final profile) => profile,
      _ => null,
    };
    final phone = profile?.phone;
    return ReviewRow(
      label: context.l10n.checkoutScreenContactNumber,
      value: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            phone == null
                ? context.l10n.checkoutScreenAddNumberFirst
                : IndianPhone.display(phone),
            style: context.text.title,
          ),
          Text(
            context.l10n.checkoutScreenPartnerCalls,
            style: context.text.caption.copyWith(
              color: context.colors.textMuted,
            ),
          ),
        ],
      ),
      actionLabel: phone == null ? context.l10n.checkoutScreenAddContactNumber : context.l10n.checkoutScreenChangeContactNumber,
      // A number that signs the customer in is fixed; one typed here can be corrected.
      action: phone == null || profile?.phoneVerified == false
          ? IdButton.text(
              label: phone == null ? context.l10n.checkoutScreenAddNumber : context.l10n.checkoutScreenChange,
              onPressed: ref.watch(checkoutProvider.select((s) => s.placing))
                  ? null
                  : () => context.push<bool>(Routes.addPhone),
            )
          : null,
    );
  }
}

class _Where extends ConsumerWidget {
  const _Where({required this.address, required this.schedule});
  final AddressDto address;
  final Schedule schedule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.text;
    void changePickup() =>
        context.canPop() ? context.pop() : context.go(Routes.schedule);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReviewRow(
          label: context.l10n.checkoutScreenPickupAddress,
          value: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(addressLabelText(context.l10n, address.label), style: t.title),
              Text(
                [
                  address.formatted,
                  if (address.landmark?.isNotEmpty ?? false) address.landmark!,
                ].join(' · '),
                style: t.body,
              ),
            ],
          ),
          action: IdButton.text(
            label: context.l10n.checkoutScreenChange,
            onPressed: () => showAddressPicker(context),
          ),
        ),
        ReviewRow(
          label: context.l10n.checkoutScreenPickup,
          value: Text(
            slotSummary(schedule.pickup!, today: schedule.today),
            style: t.body,
          ),
          action: IdButton.text(label: context.l10n.checkoutScreenChange, onPressed: changePickup),
        ),
        ReviewRow(
          label: context.l10n.checkoutScreenDelivery,
          value: Text(
            slotSummary(schedule.delivery!, today: schedule.today),
            style: t.body,
          ),
          action: IdButton.text(
            label: context.l10n.checkoutScreenChange,
            onPressed: () => showDeliverySheet(context),
          ),
        ),
      ],
    );
  }
}

/// Quick phrases for the note. Only things that are about the pickup, never promises about how the
/// clothes are handled: care requests are typed in the customer's own words.
/// The phrase goes into the note in English (staff read it); the chip shows it in the customer's language.
const _noteSuggestions = [
  'Call before arriving', // l10n-ignore: sent in the note; shown via _suggestionLabel
  'Leave with security', // l10n-ignore: sent in the note; shown via _suggestionLabel
  "Don't ring the bell", // l10n-ignore: sent in the note; shown via _suggestionLabel
];

String _suggestionLabel(AppLocalizations l10n, String phrase) => switch (phrase) {
  'Call before arriving' => l10n.checkoutScreenCallBeforeArriving, // l10n-ignore: lookup key
  'Leave with security' => l10n.checkoutScreenLeaveWithSecurity, // l10n-ignore: lookup key
  "Don't ring the bell" => l10n.checkoutScreenDontRingBell, // l10n-ignore: lookup key
  _ => phrase,
};

/// An optional note for the pickup. It is sent as the order's `instructions` and shown to staff on
/// the order page.
class _Note extends ConsumerStatefulWidget {
  const _Note();

  @override
  ConsumerState<_Note> createState() => _NoteState();
}

class _NoteState extends ConsumerState<_Note> {
  late final TextEditingController _controller = TextEditingController(
    text: ref.read(checkoutProvider).instructions,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Adds [phrase] after what is already typed, unless it is already there or would not fit.
  void _add(String phrase) {
    final text = _controller.text.trim();
    if (text.contains(phrase)) return;
    final separator = text.isEmpty ? '' : (text.endsWith('.') ? ' ' : '. ');
    final next = '$text$separator$phrase';
    if (next.length > instructionsMaxLength) return;
    _controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    ref.read(checkoutProvider.notifier).setInstructions(next);
  }

  @override
  Widget build(BuildContext context) {
    final placing = ref.watch(checkoutProvider.select((s) => s.placing));
    return ExpansionTile(
      key: const PageStorageKey('pickup-note'),
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: IdSpace.s4),
      shape: const Border(),
      collapsedShape: const Border(),
      title: Text(context.l10n.checkoutScreenNoteTitle, style: context.text.title),
      subtitle:
          ref.watch(checkoutProvider.select((s) => s.instructions.isNotEmpty))
          ? Text(
              context.l10n.checkoutScreenNoteAdded,
              style: context.text.caption.copyWith(
                color: context.colors.textMuted,
              ),
            )
          : null,
      children: [
        IdTextField(
          key: const PageStorageKey('pickup-note-input'),
          label: context.l10n.checkoutScreenNoteLabel,
          hint: context.l10n.checkoutScreenNoteHint,
          help: context.l10n.checkoutScreenNoteHelp,
          controller: _controller,
          enabled: !placing,
          minLines: 2,
          maxLines: 4,
          maxLength: instructionsMaxLength,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onChanged: ref.read(checkoutProvider.notifier).setInstructions,
        ),
        const SizedBox(height: IdSpace.s2),
        Wrap(
          spacing: IdSpace.s2,
          runSpacing: IdSpace.s2,
          children: [
            for (final phrase in _noteSuggestions)
              _Suggestion(
                label: _suggestionLabel(context.l10n, phrase),
                onTap: placing ? null : () => _add(phrase),
              ),
          ],
        ),
      ],
    );
  }
}

/// A neutral outlined control that adds a phrase to the note. At least 48 dp tall, never a filled
/// primary: the one filled button on this screen is Pay or Place order.
class _Suggestion extends StatelessWidget {
  const _Suggestion({required this.label, required this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: context.l10n.checkoutScreenAddToNote(label),
      excludeSemantics: true,
      enabled: onTap != null,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(IdRadius.md),
          side: BorderSide(color: c.borderStrong),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(IdRadius.md),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
            // widthFactor 1: centre the label vertically in the 48 dp target without stretching
            // the chip to the full row.
            child: Center(
              widthFactor: 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: IdSpace.s3,
                  vertical: IdSpace.s2,
                ),
                // No leading icon: with one, the first two phrases are a few dp too wide to share
                // a row at 390 dp, and the note would push the payment choice off the first screen.
                child: Text(
                  label,
                  style: context.text.label.copyWith(color: c.primary),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NotServed extends StatelessWidget {
  const _NotServed({required this.address});
  final AddressDto address;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.warningSoft,
          borderRadius: BorderRadius.circular(IdRadius.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(LucideIcons.mapPinOff, size: IdSize.iconMd, color: c.warning),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.l10n.checkoutScreenNotServed(address.area ?? address.city),
                style: t.body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuoteFailure extends StatelessWidget {
  const _QuoteFailure({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IdCard(
      child: Row(
        children: [
          Icon(LucideIcons.circleAlert, color: c.danger),
          const SizedBox(width: IdSpace.s3),
          Expanded(
            child: Text(
              context.l10n.checkoutScreenQuoteFailed,
              style: context.text.body,
            ),
          ),
          TextButton(onPressed: onRetry, child: Text(context.l10n.commonTryAgain)),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.online,
    required this.totalPaise,
    required this.placing,
    required this.enabled,
    required this.offline,
    required this.failed,
    required this.onChooseMethod,
    required this.onPlace,
  });

  final bool online;
  final num? totalPaise;
  final bool placing;
  final bool enabled;
  final bool offline;
  final bool failed;
  final ValueChanged<PaymentMethod> onChooseMethod;
  final VoidCallback onPlace;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    // While the keyboard is up (the pickup note) the footer shrinks to the button, so the field keeps its room.
    final keyboardUp = MediaQuery.viewInsetsOf(context).bottom > 0;
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final methods = [
      ChoiceCard(dense: true, title: context.l10n.checkoutScreenPayOnline, selected: online, onTap: () => onChooseMethod(PaymentMethod.online)),
      ChoiceCard(dense: true, title: context.l10n.checkoutScreenCashOnDelivery, selected: !online, onTap: () => onChooseMethod(PaymentMethod.cod)),
    ];
    final l10n = context.l10n;
    final amount = totalPaise == null ? null : rupees(totalPaise!);
    final label = online
        ? (amount == null ? l10n.checkoutScreenPay : l10n.checkoutScreenPayAmount(amount))
        : (amount == null ? l10n.checkoutScreenPlaceOrder : l10n.checkoutScreenPlaceOrderAmount(amount));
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
              if (offline || failed) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(
                    offline
                        ? context.l10n.checkoutScreenOffline
                        : context.l10n.checkoutScreenFailed,
                    style: t.caption.copyWith(color: c.danger),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: IdSpace.s2),
              ],
              // The way to pay stays on screen next to the button, so it never sits below the fold.
              if (!keyboardUp) ...[
                Semantics(
                  header: true,
                  child: Text(context.l10n.checkoutScreenPayWith, style: t.labelSm),
                ),
                const SizedBox(height: IdSpace.s2),
                if (stacked)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [methods[0], const SizedBox(height: IdSpace.s2), methods[1]],
                  )
                else
                  // Equal-height cards side by side: the row is only as tall as the taller card.
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: methods[0]),
                        const SizedBox(width: IdSpace.s2),
                        Expanded(child: methods[1]),
                      ],
                    ),
                  ),
                const SizedBox(height: IdSpace.s3),
              ],
              IdButton(
                label: label,
                expand: true,
                loading: placing,
                onPressed: enabled ? onPlace : null,
              ),
              const SizedBox(height: IdSpace.s2),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    online ? LucideIcons.shieldCheck : LucideIcons.banknote,
                    size: IdSize.iconSm,
                    color: c.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      online
                          ? context.l10n.checkoutScreenSecureRazorpay
                          : context.l10n.checkoutScreenCashNote,
                      style: t.caption.copyWith(color: c.textMuted),
                      textAlign: TextAlign.center,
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
