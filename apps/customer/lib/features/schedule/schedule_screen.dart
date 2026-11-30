import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../core/phone.dart';
import '../../core/slots.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/slot_picker.dart';
import '../../design/widgets/surfaces.dart';
import '../../design/widgets/review_row.dart';
import '../../l10n/l10n.dart';
import '../startup/startup.dart';
import '../support/support.dart';
import '../../core/money.dart';
import '../catalogue/catalogue.dart';
import 'express.dart';
import 'schedule.dart';

/// "Pickup time": the day and window for collection, and the earliest delivery after ironing
/// (changeable). Closed windows stay listed, dimmed, so it is clear why they can't be picked.
class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref.watch(scheduleProvider);
    final s = schedule.value;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.home),
        ),
        title: Text(context.l10n.scheduleScreenTitle, style: context.text.titleLg),
      ),
      body: schedule.when(
        loading: () => const ScheduleLoading(),
        error: (e, _) => ScheduleLoadFailure(
          offline: ApiFailure.from(e).isConnectivity,
          onRetry: () => ref.invalidate(pickupSlotsProvider),
        ),
        data: (s) => s.isEmpty
            ? const ScheduleNothingOpen()
            : SchedulePicker(
                schedule: s,
                picks: ref.read(scheduleChoiceProvider.notifier),
                onChangeDelivery: () => showDeliverySheet(context),
                aboveDelivery: [
                  if (ref.watch(expressOfferProvider) case final offer?) ExpressSwitch(offer: offer),
                ],
                afterDelivery: [
                  if (turnaroundNote(ref.watch(servicesProvider).value ?? const []) case final note?) _Caption(note),
                ],
              ),
      ),
      bottomNavigationBar: _Footer(enabled: s?.isComplete ?? false),
    );
  }
}

/// The day and window for collection, and the delivery after it. Used for booking and for changing an order's time:
/// [picks] says where the customer's taps go, [onChangeDelivery] opens the delivery sheet for the same state.
/// [before] and [afterDelivery] add notes above the pickup question and under the delivery card.
class SchedulePicker extends ConsumerWidget {
  const SchedulePicker({
    super.key,
    required this.schedule,
    required this.picks,
    required this.onChangeDelivery,
    this.before = const [],
    this.aboveDelivery = const [],
    this.afterDelivery = const [],
  });

  final Schedule schedule;
  final SchedulePicks picks;
  final VoidCallback onChangeDelivery;
  final List<Widget> before;

  /// Between the Delivery heading and the delivery card: the Express switch when booking.
  final List<Widget> aboveDelivery;
  final List<Widget> afterDelivery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.text;
    final c = context.colors;
    final choice = picks;
    final today = schedule.today!;
    final earliest = schedule.earliestPickup;
    // A full window stays listed, disabled and marked Full: it is not "closed", and it may open up again.
    final open = schedule.pickupWindows.where((s) => s.available || s.isFull).toList();
    final closed = schedule.pickupWindows.where((s) => !s.available && !s.isFull).toList();
    final anyFull = schedule.pickupWindows.any((s) => s.isFull);
    final fold = open.any((s) => s.available) && closed.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        IdSpace.s5,
        IdSpace.s5,
        IdSpace.s5,
        IdSpace.s6,
      ),
      children: [
        ...before,
        Semantics(
          header: true,
          child: Text(context.l10n.scheduleScreenWhenCollect, style: t.titleLg),
        ),
        Text(
          context.l10n.scheduleScreenWindowNote,
          style: t.bodyLg.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: IdSpace.s3),
        DateStrip(
          label: context.l10n.scheduleScreenPickupDate,
          dates: schedule.pickupDates,
          selected: schedule.pickupDate,
          today: today,
          onSelect: choice.pickDate,
        ),
        const SizedBox(height: IdSpace.s3),
        if (schedule.todayNote case final note?) ...[
          _Caption(note),
          const SizedBox(height: IdSpace.s2),
        ],
        // With something open, the closed windows fold into one line (they only say "not these").
        // With nothing open they all stay listed, so the notice below has the whole day in view.
        if (fold) ...[
          _ClosedWindows(
            names: [for (final s in closed) slotName(s.slot)],
            day: schedule.pickupDate,
            today: today,
          ),
          const SizedBox(height: IdSpace.s2),
        ],
        for (final slot in fold ? open : schedule.pickupWindows) ...[
          SlotTile(
            name: slotName(slot.slot),
            window: slotWindow(slot),
            selected:
                schedule.pickup != null &&
                slotKey(slot) == slotKey(schedule.pickup!),
            enabled: slot.available,
            closedNote: slot.isFull ? context.l10n.scheduleScreenFull : context.l10n.scheduleScreenClosed,
            onTap: () => choice.pickPickup(slot),
          ),
          const SizedBox(height: IdSpace.s2),
        ],
        if (schedule.pickup == null) ...[
          const SizedBox(height: IdSpace.s2),
          _NoneOpenNotice(
            day: schedule.pickupDate,
            today: today,
            anyFull: anyFull,
            earliest: earliest,
            onPickEarliest: earliest == null
                ? null
                : () => choice.pickPickup(earliest),
          ),
        ],
        if (schedule.pickup != null) ...[
          const SizedBox(height: IdSpace.s6),
          Semantics(header: true, child: Text(context.l10n.scheduleScreenDelivery, style: t.titleLg)),
          const SizedBox(height: IdSpace.s3),
          ...aboveDelivery,
          _DeliveryCard(schedule: schedule, onChange: onChangeDelivery),
          ...afterDelivery,
        ],
      ],
    );
  }
}

/// "Express · back tomorrow · +50%": books the order as Express. Turning it on or off reloads the delivery windows (the
/// Express hours, or the basket's own turnaround) and the bill. Shown only while the basket can be Express.
class ExpressSwitch extends ConsumerWidget {
  const ExpressSwitch({super.key, required this.offer});

  final ExpressOffer offer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    final on = ref.watch(isExpressProvider);
    final title = context.l10n.scheduleExpressTitle(offer.percent);
    void toggle(bool v) => ref.read(expressChoiceProvider.notifier).set(v);
    return Padding(
      padding: const EdgeInsets.only(bottom: IdSpace.s3),
      child: MergeSemantics(
        child: IdCard(
          onTap: () => toggle(!on),
          child: Row(
            children: [
              Icon(LucideIcons.zap, size: IdSize.iconMd, color: on ? c.warning : c.textMuted),
              const SizedBox(width: IdSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.title),
                    const SizedBox(height: 2),
                    Text(
                      context.l10n.scheduleExpressBody(offer.hours, offer.percent, rupees(offer.minFeePaise)),
                      style: t.caption.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: IdSpace.s2),
              Switch(key: const Key('express-switch'), value: on, onChanged: toggle),
            ],
          ),
        ),
      ),
    );
  }
}

/// A muted one-line note with a clock, such as "Today's pickups have closed."
class _Caption extends StatelessWidget {
  const _Caption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: IdSpace.s2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                LucideIcons.clock,
                size: IdSize.iconSm,
                color: c.textMuted,
              ),
            ),
          ),
          const SizedBox(width: IdSpace.s2),
          Expanded(
            child: Text(
              text,
              style: context.text.caption.copyWith(color: c.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Morning and Afternoon are closed for today.": the windows that cannot be chosen, in one line.
class _ClosedWindows extends StatelessWidget {
  const _ClosedWindows({
    required this.names,
    required this.day,
    required this.today,
  });

  final List<String> names;
  final String day;
  final String today;

  @override
  Widget build(BuildContext context) {
    final list = names.length < 2
        ? names.join()
        : context.l10n.scheduleScreenListAnd(names.sublist(0, names.length - 1).join(', '), names.last);
    return _Caption(
      day == today
          ? context.l10n.scheduleScreenClosedToday(names.length, list)
          : context.l10n.scheduleScreenClosedOn(names.length, list, dayLong(day)),
    );
  }
}

/// "Today's pickups have closed. The earliest is Sat, 7 – 11 AM." with a button that takes it.
class _NoneOpenNotice extends StatelessWidget {
  const _NoneOpenNotice({
    required this.day,
    required this.today,
    required this.anyFull,
    required this.earliest,
    required this.onPickEarliest,
  });

  final String day;
  final String today;

  /// Some of the day's windows are full (the rest are closed): say so, because "closed" would be wrong.
  final bool anyFull;
  final SlotOptionDto? earliest;
  final VoidCallback? onPickEarliest;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final what = anyFull
        ? (day == today ? context.l10n.scheduleTodayFullOrClosed : context.l10n.scheduleScreenDayFull(dayLong(day)))
        : day == today
        ? context.l10n.scheduleTodayClosed
        : context.l10n.scheduleScreenDayNoneOpen(dayLong(day));
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.primarySoft,
          borderRadius: BorderRadius.circular(IdRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  LucideIcons.clock,
                  size: IdSize.iconMd,
                  color: c.onPrimarySoft,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    earliest == null
                        ? context.l10n.scheduleScreenCheckBack(what)
                        : keepWindowTogether(context.l10n.scheduleScreenEarliestIs(what, slotSummary(earliest!, today: today))),
                    style: t.body,
                  ),
                ),
              ],
            ),
            if (earliest != null) ...[
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(left: 30),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.surface,
                    foregroundColor: c.onPrimarySoft,
                  ),
                  onPressed: onPickEarliest,
                  child: Text(
                    context.l10n.scheduleScreenPickEarliest(dayChipTop(earliest!.date, today: today), slotWindow(earliest!)),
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

class _DeliveryCard extends ConsumerWidget {
  const _DeliveryCard({required this.schedule, required this.onChange});
  final Schedule schedule;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    final options = schedule.deliverySlots;
    final delivery = schedule.delivery;

    if (options == null || options.isLoading && !options.hasValue) {
      return Semantics(label: context.l10n.scheduleScreenFindingDelivery, child: ExcludeSemantics(child: Container(height: 64, color: c.surfaceSoft)));
    }
    if (options.hasError && !options.hasValue) {
      return IdCard(
        child: Semantics(
          liveRegion: true,
          child: Row(
            children: [
              Icon(LucideIcons.circleAlert, color: c.danger),
              const SizedBox(width: IdSpace.s3),
              Expanded(
                child: Text(context.l10n.scheduleScreenDeliveryLoadFailed, style: t.body),
              ),
              TextButton(
                onPressed: () => ref.invalidate(deliverySlotsProvider(schedule.deliveryQuery!)),
                child: Text(context.l10n.commonTryAgain),
              ),
            ],
          ),
        ),
      );
    }
    if (delivery == null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.warningSoft,
          borderRadius: BorderRadius.circular(IdRadius.md),
        ),
        child: Semantics(
          liveRegion: true,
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
                child: Text(
                  context.l10n.scheduleScreenNoDelivery,
                  style: t.body,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return ReviewRow(
      label: schedule.deliveryIsEarliest ? context.l10n.scheduleScreenEarliestDelivery : context.l10n.scheduleScreenYourDelivery,
      value: Text(slotSummary(delivery, today: schedule.today), style: t.title),
      action: IdButton.text(label: context.l10n.scheduleScreenChange, onPressed: onChange),
    );
  }
}

/// "Delivery time": any open window after the earliest the services allow. For a booking by default (the basket's
/// slowest service); to change an order's time, pass that order's [source], [picks] and [turnaroundHours].
Future<void> showDeliverySheet(
  BuildContext context, {
  ProviderListenable<AsyncValue<Schedule>>? source,
  SchedulePicks? picks,
  int? turnaroundHours,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _DeliverySheet(source: source, picks: picks, turnaroundHours: turnaroundHours),
    );

/// Under "Delivery time": why the earlier windows are closed.
String deliverySheetNote(int hours, {required bool order}) =>
    order ? appStrings.scheduleScreenOrderTakes(aboutHours(hours)) : appStrings.scheduleScreenBasketTakes(aboutHours(hours));

class _DeliverySheet extends ConsumerStatefulWidget {
  const _DeliverySheet({this.source, this.picks, this.turnaroundHours});
  final ProviderListenable<AsyncValue<Schedule>>? source;
  final SchedulePicks? picks;
  final int? turnaroundHours;

  @override
  ConsumerState<_DeliverySheet> createState() => _DeliverySheetState();
}

class _DeliverySheetState extends ConsumerState<_DeliverySheet> {
  String? _date;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final c = context.colors;
    final schedule = ref.watch(widget.source ?? scheduleProvider).value;
    final SchedulePicks picks = widget.picks ?? ref.read(scheduleChoiceProvider.notifier);
    final slots = schedule?.deliverySlots?.value ?? const <SlotOptionDto>[];
    final dates = schedule?.deliveryDates ?? const <String>[];
    final date = dates.contains(_date)
        ? _date!
        : (schedule?.delivery?.date ?? (dates.isEmpty ? '' : dates.first));
    final booking = widget.source == null;
    final express = booking && ref.read(isExpressProvider) ? ref.read(expressOfferProvider)?.hours : null;
    final hours = express ?? (booking ? ref.read(basketTurnaroundHoursProvider) : widget.turnaroundHours) ??
        ref.read(startupProvider).value?.config.minTurnaroundHours.toInt() ??
        20;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          IdSpace.s5,
          0,
          IdSpace.s5,
          IdSpace.s4,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(context.l10n.scheduleScreenDeliveryTime, style: t.titleLg),
            ),
            Text(
              deliverySheetNote(hours, order: !booking),
              style: t.bodyLg.copyWith(color: c.textMuted),
            ),
            const SizedBox(height: IdSpace.s4),
            if (dates.isNotEmpty)
              DateStrip(
                label: context.l10n.scheduleScreenDeliveryDate,
                dates: dates,
                selected: date,
                today: schedule!.today!,
                onSelect: (d) => setState(() => _date = d),
              ),
            const SizedBox(height: IdSpace.s3),
            for (final slot in slots.where((s) => s.date == date)) ...[
              SlotTile(
                name: slotName(slot.slot),
                window: slotWindow(slot),
                selected:
                    schedule?.delivery != null &&
                    slotKey(slot) == slotKey(schedule!.delivery!),
                enabled: slot.available,
                closedNote: context.l10n.scheduleScreenTooSoon,
                onTap: () => picks.pickDelivery(slot),
              ),
              const SizedBox(height: IdSpace.s2),
            ],
            const SizedBox(height: IdSpace.s2),
            IdButton(
              label: context.l10n.commonDone,
              expand: true,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.enabled});
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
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
          child: IdButton(
            label: context.l10n.commonContinue,
            expand: true,
            onPressed: enabled ? () => context.push(Routes.checkout) : null,
          ),
        ),
      ),
    );
  }
}

class ScheduleLoading extends StatelessWidget {
  const ScheduleLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget block(double w, double h, {double radius = IdRadius.md}) =>
        Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: c.surfaceSoft,
            borderRadius: BorderRadius.circular(radius),
          ),
        );
    return Semantics(
      label: context.l10n.scheduleScreenLoading,
      child: ExcludeSemantics(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(IdSpace.s5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              block(220, 22),
              const SizedBox(height: IdSpace.s4),
              Wrap(
                children: [
                  for (var i = 0; i < 4; i++) ...[
                    block(64, 72),
                    const SizedBox(width: IdSpace.s2),
                  ],
                ],
              ),
              const SizedBox(height: IdSpace.s4),
              for (var i = 0; i < 3; i++) ...[
                SizedBox(
                  width: double.infinity,
                  child: block(double.infinity, 64),
                ),
                const SizedBox(height: IdSpace.s2),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ScheduleLoadFailure extends StatelessWidget {
  const ScheduleLoadFailure({super.key, required this.offline, required this.onRetry});
  final bool offline;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return ListView(
      padding: const EdgeInsets.all(IdSpace.s5),
      children: [
        IdCard(
          padding: const EdgeInsets.symmetric(
            horizontal: IdSpace.s5,
            vertical: IdSpace.s8,
          ),
          child: Semantics(
            liveRegion: true,
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: c.dangerSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    offline ? LucideIcons.wifiOff : LucideIcons.circleAlert,
                    size: IdSize.iconLg,
                    color: c.danger,
                  ),
                ),
                const SizedBox(height: IdSpace.s3),
                Text(context.l10n.scheduleScreenLoadFailed, style: t.titleLg),
                const SizedBox(height: IdSpace.s2),
                Text(
                  offline
                      ? context.l10n.scheduleScreenOffline
                      : context.l10n.scheduleScreenTryLater,
                  style: t.body.copyWith(color: c.textMuted),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: IdSpace.s4),
                IdButton.tonal(
                  label: context.l10n.commonTryAgain,
                  icon: LucideIcons.refreshCw,
                  onPressed: onRetry,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The API listed no windows at all (every day closed).
class ScheduleNothingOpen extends ConsumerWidget {
  const ScheduleNothingOpen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    final phone = Support.of(ref).phone;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(IdSpace.s6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.clock, size: 32, color: c.textMuted),
            const SizedBox(height: IdSpace.s4),
            Text(
              context.l10n.scheduleScreenNothingOpenTitle,
              style: t.titleLg,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: IdSpace.s2),
            Text(
              context.l10n.scheduleScreenNothingOpenBody,
              style: t.body.copyWith(color: c.textMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: IdSpace.s4),
            IdButton.outline(
              label: context.l10n.scheduleScreenCall(IndianPhone.display(phone)),
              icon: LucideIcons.phone,
              onPressed: () => Support.dial(phone, context: context),
            ),
          ],
        ),
      ),
    );
  }
}
