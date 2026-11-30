import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/money.dart';
import '../../core/order_missed.dart';
import '../../core/order_status.dart';
import '../../core/order_text.dart';
import '../../core/slots.dart';
import '../../data/api/export.dart';
import '../theme.dart';
import 'express_badge.dart';
import 'service_art.dart';
import 'surfaces.dart';
import '../../l10n/l10n.dart';

/// An order in the list. Active orders show pickup and delivery windows and a Track (or Pay now)
/// action; finished ones show what happened to the money and a Details action. A pickup whose window passed with
/// nothing collected reads "Missed pickup" and offers "Pick a new time".
class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    required this.onOpen,
    this.onPay,
    this.onRepeat,
    this.onReschedule,
  });

  final OrderDto order;

  /// Opens the order (Track / Details).
  final VoidCallback onOpen;

  /// "Pay now", shown when something is due.
  final VoidCallback? onPay;

  /// "Book again", offered on finished orders: puts the same items in a new basket.
  final VoidCallback? onRepeat;

  /// "Pick a new time", offered when the pickup was missed and the order can still be moved.
  final VoidCallback? onReschedule;

  bool get _finished =>
      order.status == OrderStatus.delivered ||
      order.status == OrderStatus.cancelled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final l10n = context.l10n;
    final missed = pickupMissed(order);
    final reschedule = missed && order.canReschedule && onReschedule != null;
    final due = !_finished && !missed && canPayNow(order);
    final today = istToday();

    final summary = _finished
        ? '${order.status == OrderStatus.cancelled ? (order.pickedUpAt == null ? l10n.orderCardCancelledBeforePickup : l10n.orderCardCancelled) : itemsBrief(order)}'
              ' · ${istDayLabel((order.status == OrderStatus.cancelled ? order.cancelledAt : order.deliveredAt) ?? order.updatedAt)}'
        : itemsBrief(order);
    final statusLabel = orderStatusLabel(order);

    final amountAndNote = Wrap(
      spacing: IdSpace.s2,
      runSpacing: IdSpace.s1,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          rupees(order.totalPaise),
          style: t.titleLg.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
            color: order.status == OrderStatus.cancelled ? c.textMuted : null,
            decoration: order.status == OrderStatus.cancelled
                ? TextDecoration.lineThrough
                : null,
          ),
        ),
        if (order.isExpress) const ExpressBadge(),
        if (_finished)
          Text(
            settledNote(order),
            style: t.caption.copyWith(color: c.textMuted),
          )
        else
          _PaymentChip(order, due: due),
      ],
    );
    final details = TextButton(
      onPressed: reschedule ? onReschedule : (due && onPay != null ? onPay : onOpen),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.only(left: IdSpace.s3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            reschedule
                ? l10n.orderCardPickNewTime
                : due && onPay != null
                ? l10n.orderCardPayNow
                : (_finished || missed ? l10n.orderCardDetails : l10n.orderCardTrack),
          ),
          const SizedBox(width: 2),
          const Icon(LucideIcons.chevronRight, size: IdSize.iconSm),
        ],
      ),
    );

    return Semantics(
      container: true,
      label:
          '${order.orderNumber}, $statusLabel, ${rupees(order.totalPaise)}',
      child: IdCard(
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ServiceArtTile(
                  ServiceArt.match(
                    order.items.firstOrNull?.name ?? '',
                    fallback: ServiceArt.pickupBag,
                  ),
                  size: 44,
                ),
                const SizedBox(width: IdSpace.s3),
                // Status and number share a baseline: the number is a muted reference on the right, not a second title.
                // At large text sizes the number moves under the status rather than squeezing it.
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final status = Text(
                        statusLabel,
                        // A missed pickup is in the warning colour; the words say it too, so colour is not the only signal.
                        style: t.titleLg.copyWith(color: missed ? c.warning : null),
                      );
                      final number = Text(
                        order.orderNumber,
                        style: t.orderId.copyWith(color: c.textMuted),
                      );
                      if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [status, number],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(child: status),
                          const SizedBox(width: IdSpace.s2),
                          number,
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: IdSpace.s2),
            Text(
              summary,
              style: t.body.copyWith(color: c.textMuted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (!_finished) ...[
              const SizedBox(height: IdSpace.s3),
              _ProgressSteps(order.status, missed: missed),
            ],
            if (!_finished) ...[
              const SizedBox(height: IdSpace.s3),
              Container(
                padding: const EdgeInsets.symmetric(vertical: IdSpace.s3),
                child: Builder(
                  builder: (context) {
                    // The hours stay together: "11 AM – 4 PM" never splits as "11 AM – 4 / PM".
                    final pickup = order.pickedUpAt != null
                        ? _Kv(l10n.orderCardPickedUp, istDayLabel(order.pickedUpAt!))
                        : _Kv(
                            missed ? l10n.orderCardPickupMissed : l10n.orderCardPickup,
                            keepWindowTogether('${dayLong(order.pickupDate, today: today)}, ${windowFromLabel(order.pickupSlotLabel)}'),
                          );
                    // A missed pickup's delivery date is no longer an estimate: it follows the new pickup.
                    final delivery = missed
                        ? _Kv(l10n.orderCardDelivery, l10n.orderCardAfterNewPickup)
                        : _Kv(
                            deliveryEstimateMissed(order)
                                ? l10n.orderCardDeliveryEstimateMissed
                                : l10n.orderCardDelivery,
                            keepWindowTogether('${dayLong(order.deliveryDate, today: today)}, ${windowFromLabel(order.deliverySlotLabel)}'),
                          );
                    // Side by side until large text leaves each half too narrow to read, then one above the other.
                    return MediaQuery.textScalerOf(context).scale(1) > 1.3
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              pickup,
                              const SizedBox(height: IdSpace.s2),
                              delivery,
                            ],
                          )
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: pickup),
                              const SizedBox(width: IdSpace.s3),
                              Expanded(child: delivery),
                            ],
                          );
                  },
                ),
              ),
            ],
            const SizedBox(height: IdSpace.s3),
            if (_finished && onRepeat != null) ...[
              amountAndNote,
              // Two short actions in a Wrap, so large text puts one under the other instead of
              // overflowing a Row.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: onRepeat,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.only(right: IdSpace.s3),
                    ),
                    icon: const Icon(LucideIcons.repeat, size: IdSize.iconSm),
                    label: Text(l10n.orderCardBookAgain),
                  ),
                  details,
                ],
              ),
            ] else
              Row(
                children: [
                  Expanded(child: amountAndNote),
                  details,
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Kv extends StatelessWidget {
  const _Kv(this.k, this.v);
  final String k;
  final String v;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        k,
        style: context.text.caption.copyWith(color: context.colors.textMuted),
      ),
      Text(v, style: context.text.label.copyWith(fontWeight: FontWeight.w600)),
    ],
  );
}

/// "Paid", "₹180 due" or "Pay at delivery".
class _PaymentChip extends StatelessWidget {
  const _PaymentChip(this.order, {required this.due});
  final OrderDto order;
  final bool due;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final paid = order.paymentStatus == PaymentStatus.paid;
    final (bg, fg, icon, text) = paid
        ? (c.successSoft, c.success, LucideIcons.check, context.l10n.orderCardPaid)
        : due
        ? (
            c.warningSoft,
            c.warning,
            null,
            context.l10n.orderCardDue(rupees(order.amountDuePaise)),
          )
        : (c.surfaceSoft, c.textMuted, null, context.l10n.orderCardPayAtDelivery);
    return Container(
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(IdRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: IdSize.iconSm, color: fg),
            const SizedBox(width: IdSpace.s1),
          ],
          Flexible(
            child: Text(text, style: context.text.labelSm.copyWith(color: fg)),
          ),
        ],
      ),
    );
  }
}

/// Five short bars under an active order, one per step of the order's timeline (Booked, Picked up, Cleaning, Out for
/// delivery, Delivered), filled up to where the order is. A missed pickup's first bar is amber.
class _ProgressSteps extends StatelessWidget {
  const _ProgressSteps(this.status, {required this.missed});

  final OrderStatus status;
  final bool missed;

  static const _steps = 5;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final done = status.timelineStep;
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < _steps; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  color: i < done ? (missed ? c.warning : c.primary) : c.border,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The design's two-way switch under a screen title: "Active (2)" / "Past".
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  /// Read out by screen readers.
  final String label;
  final List<String> options;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Semantics(
      container: true,
      label: label,
      child: Container(
        padding: const EdgeInsets.all(IdSpace.s1),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(IdRadius.full),
          boxShadow: [
            BoxShadow(
              color: c.royal.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            for (final (i, option) in options.indexed)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == selected,
                  label: option,
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(IdRadius.full),
                    onTap: () => onSelect(i),
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: IdSize.touchTarget,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i == selected ? c.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(IdRadius.full),
                      ),
                      child: Text(
                        option,
                        style: t.label.copyWith(
                          color: i == selected ? c.onPrimary : c.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
