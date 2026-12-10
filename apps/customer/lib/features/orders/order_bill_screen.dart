import '../../core/quantities.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../core/money.dart';
import '../../core/order_missed.dart';
import '../../core/order_text.dart';
import '../../core/slots.dart';
import '../../core/text_wrap.dart';
import '../../data/api_client.dart';
import '../../l10n/l10n.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_pill.dart';
import '../../design/widgets/surfaces.dart';
import 'care_note_view.dart';
import 'order_detail_screen.dart' show orderPayFooter;
import 'order_repository.dart';
import 'receipt_pdf.dart';
import 'refund_list.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/state_view.dart';

/// "Items and bill": what was counted, what it costs, what has been paid and what is still due.
class OrderBillScreen extends ConsumerWidget {
  const OrderBillScreen({super.key, required this.orderId, this.initial});

  final String orderId;
  final OrderDto? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(orderProvider(orderId));
    final order = async.value ?? initial;
    final c = context.colors;
    final t = context.text;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.orders),
        ),
        title: Text(context.l10n.orderBillTitle, style: t.titleLg),
      ),
      // Money still owed: pay from the bill itself, the same button as on Order detail.
      bottomNavigationBar: order == null ? null : orderPayFooter(context, order),
      body: order == null
          ? async.hasError ? StateView(icon: LucideIcons.circleAlert, title: context.l10n.orderBillLoadFailed,
              body: context.l10n.commonCheckConnection, primary: IdButton(label: context.l10n.commonTryAgain, onPressed: () => ref.invalidate(orderProvider(orderId))))
            : const IdLoading()
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                IdSpace.s5,
                IdSpace.s5,
                IdSpace.s5,
                IdSpace.s6,
              ),
              children: [
                if (async.hasError) ...[
                  Text(context.l10n.orderBillSavedCopy, style: t.body),
                  IdButton.text(label: context.l10n.commonTryAgain, onPressed: () => ref.invalidate(orderProvider(orderId))),
                ],
                _Head(order),
                const SizedBox(height: IdSpace.s4),
                IdCard(
                  // No side padding: the items line up with the totals below, on the page's own 20 dp edge.
                  padding: const EdgeInsets.symmetric(vertical: IdSpace.s1),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(
                          top: IdSpace.s3,
                          bottom: IdSpace.s1,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(context.l10n.orderBillItems, style: t.title),
                            ),
                            if (order.pickedUpAt != null)
                              Text(
                                context.l10n.orderBillCountedAtPickup,
                                style: t.caption.copyWith(color: c.textMuted),
                              ),
                          ],
                        ),
                      ),
                      for (final (i, item) in order.items.indexed) ...[
                        if (i > 0) const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: IdSpace.s3,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.name, style: t.title),
                                    Text(
                                      '${item.quantity.toInt()} × ${rupees(item.unitPricePaise)} ${unitRateLabel(item.unit)}',
                                      style: t.caption.copyWith(
                                        color: c.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                rupees(item.lineTotalPaise),
                                style: t.label.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: IdSpace.s4),
                _Bill(order),
                if (hasCareNote(order)) ...[
                  const SizedBox(height: IdSpace.s4),
                  OrderCareNote(order: order),
                ],
                if (order.refunds?.isNotEmpty ?? false) ...[
                  const SizedBox(height: IdSpace.s5),
                  RefundList(order: order),
                ],
                const SizedBox(height: IdSpace.s5),
                ShareReceiptButton(order: order),
              ],
            ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head(this.order);
  final OrderDto order;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final paid = order.paymentStatus == PaymentStatus.paid;
    final l10n = context.l10n;
    final dates = [
      if (order.pickedUpAt != null)
        l10n.orderBillPickedUp(istDayLabel(order.pickedUpAt!)),
      if (order.deliveredAt != null)
        l10n.orderBillDelivered(istDayLabel(order.deliveredAt!))
      else if (pickupMissed(order))
        // The booked delivery date means nothing once the pickup was missed.
        l10n.orderBillPickupMissed(missedPickupDay(order))
      else
        l10n.orderBillDelivery(dayLong(order.deliveryDate)),
    ].join(' · ');
    return IdCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(order.orderNumber, style: t.orderId)),
              // Wraps rather than overflowing next to a long order number at large text.
              Flexible(
                // The Row splits its width between the number and the pill: keep the pill at the right edge of its half.
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: IdPill(
                  label: paid
                      ? l10n.orderBillPaid
                      : order.paymentStatus == PaymentStatus.refunded
                      ? l10n.orderBillRefundActivity
                      : (order.amountDuePaise > 0 ? l10n.orderBillAmountDue(rupees(order.amountDuePaise)) : l10n.orderBillUnpaid),
                  background: paid ? c.successSoft : c.warningSoft,
                  foreground: paid ? c.success : c.warning,
                  icon: paid ? LucideIcons.check : null,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: IdSpace.s1),
          Text(dates, style: t.caption.copyWith(color: c.textMuted)),
        ],
      ),
    );
  }
}

class _Bill extends StatelessWidget {
  const _Bill(this.order);
  final OrderDto order;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final figures = [const FontFeature.tabularFigures()];
    Widget row(String k, String v, {Color? color, FontWeight? weight}) => Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            k,
            style: t.bodyLg.copyWith(color: color, fontWeight: weight),
          ),
        ),
        const SizedBox(width: IdSpace.s3),
        Text(
          v,
          style: t.bodyLg.copyWith(
            color: color,
            fontWeight: weight,
            fontFeatures: figures,
          ),
        ),
      ],
    );
    final how = paidHow(order);
    final l10n = context.l10n;
    return IdCard(
      child: Column(
        children: [
          row(order.items.every((i) => i.unit == ItemUnit.piece) ? l10n.orderBillItemsCount(pieceCount(order)) : l10n.orderBillItems, rupees(order.subtotalPaise)),
          if (order.items.any((i) => i.unit != ItemUnit.piece)) Text(piecesLabel(order), style: t.caption),
          if (order.discountPaise > 0) ...[
            const SizedBox(height: 10),
            row(
              order.promoCode ?? l10n.orderBillDiscount,
              '−${rupees(order.discountPaise)}',
              color: c.success,
              weight: FontWeight.w600,
            ),
          ],
          const SizedBox(height: 10),
          row(
            l10n.orderBillTravelCharge,
            travelChargeLabel(order.deliveryFeePaise),
            color: c.textMuted,
          ),
          if (order.isExpress) ...[
            const SizedBox(height: 10),
            row(l10n.orderBillExpressCharge, rupees(order.expressFeePaise), color: c.textMuted),
          ],
          if (keptTravelPaise(order) > 0)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                keepLastWordsTogether(l10n.orderBillTravelKept),
                style: t.caption.copyWith(color: c.textMuted),
              ),
            ),
          const SizedBox(height: IdSpace.s3),
          Container(
            padding: const EdgeInsets.only(top: IdSpace.s3),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.borderStrong)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(l10n.orderBillTotal, style: t.titleLg),
                    Text(
                      rupees(order.totalPaise),
                      style: t.titleLg.copyWith(fontFeatures: figures),
                    ),
                  ],
                ),
                if (order.paidPaise > 0) ...[
                  const SizedBox(height: 10),
                  row(
                    how,
                    rupees(order.paidPaise),
                    color: c.success,
                    weight: FontWeight.w600,
                  ),
                ],
                if (completedRefundPaise(order) > 0) ...[
                  const SizedBox(height: 10),
                  row(
                    l10n.orderBillRefunded,
                    rupees(completedRefundPaise(order)),
                    color: c.textMuted,
                  ),
                ],
                if (pendingRefundPaise(order) > 0) ...[
                  const SizedBox(height: 10),
                  row(l10n.orderBillRefundPending, rupees(pendingRefundPaise(order))),
                ],
                // "Due ₹0" on a settled bill reads as a debt; only show what is actually owed.
                if (order.amountDuePaise > 0) ...[
                  const SizedBox(height: 10),
                  row(l10n.orderBillDue, rupees(order.amountDuePaise)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
