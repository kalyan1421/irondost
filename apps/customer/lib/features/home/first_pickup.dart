import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../addresses/addresses_controller.dart';
import '../basket/basket.dart';
import '../checkout/care_note.dart';
import '../orders/orders_list.dart';
import '../push/push_source.dart';
import '../schedule/schedule.dart';
import 'home_layout.dart';

/// Whether notifications are allowed on this phone. Read again each time the card is built afresh.
final pushPermissionProvider = FutureProvider.autoDispose<PushPermission>((
  ref,
) async {
  try {
    return await ref.watch(pushSourceProvider).permission();
  } catch (_) {
    return PushPermission.denied; // no push on this device
  }
});

enum FirstPickupStep { address, notifications, basket, slot, careNote }

/// One row of the checklist: done or not, and whether it can be skipped.
typedef FirstPickupItem = ({FirstPickupStep step, bool done, bool optional});

/// The checklist for a customer who has not had a delivery yet, worked out from what the app already holds. Null when
/// the card should not show: a delivery has happened, an order is on its way, or the orders have not loaded yet.
List<FirstPickupItem>? firstPickupChecklist({
  required OrderList? active,
  required OrderList? past,
  required bool hasAddress,
  required bool notificationsOn,
  required bool basketStarted,
  required bool slotPicked,
  required bool careNote,
}) {
  if (active == null || past == null) return null;
  if (active.items.isNotEmpty) return null; // the active order card takes over
  if (past.items.any((o) => o.status == OrderStatus.delivered)) return null;
  return [
    (step: FirstPickupStep.address, done: hasAddress, optional: false),
    (
      step: FirstPickupStep.notifications,
      done: notificationsOn,
      optional: false,
    ),
    (step: FirstPickupStep.basket, done: basketStarted, optional: false),
    (step: FirstPickupStep.slot, done: slotPicked, optional: false),
    (step: FirstPickupStep.careNote, done: careNote, optional: true),
  ];
}

/// "Ready for your first pickup?": what is done and what is left before the first booking, each row opening its screen.
class FirstPickupCard extends ConsumerWidget {
  const FirstPickupCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Past orders are only loaded when nothing is in progress (the active order card covers that case).
    final active = ref.watch(ordersListProvider(Scope.active)).value;
    if (active == null || active.items.isNotEmpty) {
      return const SizedBox.shrink();
    }
    // Outside the service area nothing can be booked yet, so a checklist towards a booking would only mislead.
    final address = ref.watch(selectedAddressProvider);
    if (address != null && !address.serviceable) return const SizedBox.shrink();
    final care = ref.watch(careNoteProvider);
    final items = firstPickupChecklist(
      active: active,
      past: ref.watch(ordersListProvider(Scope.past)).value,
      hasAddress: ref.watch(addressesProvider).value?.isNotEmpty ?? false,
      notificationsOn:
          ref.watch(pushPermissionProvider).value == PushPermission.granted,
      basketStarted: ref.watch(basketCountProvider) > 0,
      // Once there is a basket, checkout already holds the earliest open window: that counts as picked.
      slotPicked: ref.watch(scheduleChoiceProvider).pickup != null || ref.watch(basketCountProvider) > 0,
      careNote: care.note.trim().isNotEmpty || care.photos.isNotEmpty,
    );
    if (items == null) return const SizedBox.shrink();
    final c = context.colors;
    final t = context.text;
    final required = items.where((i) => !i.optional).toList();
    final left = required.where((i) => !i.done).length;
    bool done(FirstPickupStep step) => items.any((i) => i.step == step && i.done);
    final basket = done(FirstPickupStep.basket);
    final slot = done(FirstPickupStep.slot);

    String routeFor(FirstPickupStep step) => switch (step) {
      FirstPickupStep.address => done(step) ? Routes.addresses : Routes.addressPin,
      FirstPickupStep.notifications => Routes.notificationPermission,
      FirstPickupStep.basket => Routes.book,
      // The times are on checkout now (#99): change them there.
      FirstPickupStep.slot => basket ? Routes.checkout : Routes.book,
      FirstPickupStep.careNote =>
        basket ? (slot ? Routes.checkout : Routes.basket) : Routes.book,
    };

    Future<void> open(FirstPickupStep step) async {
      final route = routeFor(step);
      // The basket is a tab: switch to it rather than stacking a second copy of the tabs. Checkout opens over it, so Back
      // (and "Change" on the times) lands on the basket.
      if (route == Routes.basket || route == Routes.checkout) {
        final router = GoRouter.of(context);
        router.go(Routes.basket);
        if (route == Routes.checkout) {
          await router.push<Object?>(Routes.checkout);
        }
        return;
      }
      await context.push<Object?>(route);
      if (step == FirstPickupStep.notifications) {
        ref.invalidate(pushPermissionProvider);
      }
    }

    // Nearly there: one compact line with the next step, instead of a list that is mostly ticks.
    if (required.length - left >= 3) {
      final next = items.where((i) => !i.done).firstOrNull;
      return Padding(
        padding: const EdgeInsets.only(top: homeSectionGap),
        child: _Compact(
          done: required.length - left,
          of: required.length,
          next: next,
          onNext: next == null ? null : () => open(next.step),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: homeSectionGap),
      child: IdCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(context.l10n.firstPickupTitle, style: t.titleLg),
            ),
            const SizedBox(height: IdSpace.s1),
            Text(
              left == 0
                  ? context.l10n.firstPickupAllSet
                  : context.l10n.firstPickupStepsToGo(left),
              style: t.body.copyWith(color: c.textMuted),
            ),
            const SizedBox(height: IdSpace.s3),
            for (final item in items)
              _Row(item: item, onTap: () => open(item.step)),
          ],
        ),
      ),
    );
  }
}

/// "3 of 4 ready for your first pickup", and a button for the step that is left.
class _Compact extends StatelessWidget {
  const _Compact({
    required this.done,
    required this.of,
    required this.next,
    required this.onNext,
  });

  final int done;
  final int of;
  final FirstPickupItem? next;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final allSet = done == of;
    return IdCard(
      padding: const EdgeInsets.fromLTRB(
        IdSpace.s4,
        IdSpace.s2,
        IdSpace.s2,
        IdSpace.s2,
      ),
      child: Row(
        children: [
          SizedBox(
            width: IdSize.iconLg,
            height: IdSize.iconLg,
            // The line beside it says the same in words.
            child: ExcludeSemantics(
              child: CircularProgressIndicator(
                value: done / of,
                strokeWidth: 3,
                color: c.success,
                backgroundColor: c.border,
              ),
            ),
          ),
          const SizedBox(width: IdSpace.s3),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                allSet
                    ? context.l10n.firstPickupReady
                    : context.l10n.firstPickupProgress(done, of),
                style: t.body.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          if (next case final step?)
            TextButton( // token-ignore: a compact inline action in the checklist row
              onPressed: onNext,
              child: Text(
                _Row.action(context.l10n, step.step),
                style: t.label.copyWith(color: c.primary),
              ),
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.item, required this.onTap});
  final FirstPickupItem item;
  final VoidCallback onTap;

  /// The button for a step that is still to do, in the compact card.
  static String action(AppLocalizations l, FirstPickupStep s) => switch (s) {
    FirstPickupStep.address => l.firstPickupActionAddress,
    FirstPickupStep.notifications => l.firstPickupActionNotifications,
    FirstPickupStep.basket => l.firstPickupActionBasket,
    FirstPickupStep.slot => l.firstPickupActionSlot,
    FirstPickupStep.careNote => l.firstPickupActionCareNote,
  };

  static String label(AppLocalizations l, FirstPickupStep s) => switch (s) {
    FirstPickupStep.address => l.firstPickupLabelAddress,
    FirstPickupStep.notifications => l.firstPickupLabelNotifications,
    FirstPickupStep.basket => l.firstPickupLabelBasket,
    FirstPickupStep.slot => l.firstPickupLabelSlot,
    FirstPickupStep.careNote => l.firstPickupLabelCareNote,
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final l = context.l10n;
    final name = label(l, item.step);
    return Semantics(
      button: true,
      label: switch ((item.optional, item.done)) {
        (false, true) => l.firstPickupRowDone(name),
        (false, false) => l.firstPickupRowNotDone(name),
        (true, true) => l.firstPickupRowOptionalDone(name),
        (true, false) => l.firstPickupRowOptionalNotDone(name),
      },
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(IdRadius.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: item.done ? c.success : c.surface,
                  border: item.done
                      ? null
                      : Border.all(color: c.borderStrong, width: 2),
                ),
                child: item.done
                    ? Icon(LucideIcons.check, size: 14, color: c.onPrimary)
                    : null,
              ),
              const SizedBox(width: IdSpace.s3),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: name,
                    children: [
                      if (item.optional)
                        TextSpan(
                          text: l.firstPickupOptional,
                          style: t.body.copyWith(color: c.textMuted),
                        ),
                    ],
                  ),
                  // Done reads as done (a green tick, quieter text), never struck through like something cancelled.
                  style: t.bodyLg.copyWith(
                    color: item.done ? c.textMuted : c.text,
                  ),
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                size: IdSize.iconSm,
                color: c.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
