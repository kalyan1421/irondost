import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/external_launcher.dart';
import '../../core/format.dart';
import '../../core/order_status_ui.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/status_chip.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../dues/dues_providers.dart';
import '../orders/orders_providers.dart';
import '../payments/payments_providers.dart';
import '../payments/upi_decision_dialogs.dart';
import '../today/today_providers.dart';
import 'order_detail_providers.dart';

bool hasOrderCareNote(OrderDto order) {
  final note = order.careNote?.trim();
  return (note != null && note.isNotEmpty) || order.carePhotoUrls.isNotEmpty;
}

bool hasOrderDeliveryCode(OrderDto order) {
  if (order.status == OrderStatus.cancelled) return false;
  final code = order.deliveryCode?.trim();
  final reason = order.deliveredWithoutCodeReason?.trim();
  return (code != null && code.isNotEmpty) ||
      (reason != null && reason.isNotEmpty);
}

/// 1. Header card: order number, status chip, Express badge, placed time/source, total/paid/due, and dues/refund notices.
class OrderHeaderCard extends StatelessWidget {
  const OrderHeaderCard({super.key, required this.order});

  final OrderDto order;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final placedWhen = formatIstDateTime(order.createdAt);
    final placedText = order.source == OrderSource.admin
        ? l10n.orderPlacedByPhone(placedWhen)
        : l10n.orderPlacedInApp(placedWhen);

    final refundable = (order.refundablePaise ?? 0).toInt();
    final showRefundDue =
        order.status == OrderStatus.cancelled && refundable > 0;
    final showDuesAfterDelivery =
        order.duesWaivedAt == null &&
        order.dueState == DueState.dueAfterDelivery &&
        order.amountDuePaise > 0;

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: IdSpace.s2,
            runSpacing: IdSpace.s2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(order.orderNumber, style: t.orderIdLg),
              OrderStatusChip(status: order.status),
              if (order.isExpress) const ExpressBadge(),
            ],
          ),
          const SizedBox(height: IdSpace.s2),
          Text(placedText, style: t.caption.copyWith(color: c.textMuted)),
          const SizedBox(height: IdSpace.s4),
          Container(
            padding: const EdgeInsets.all(IdSpace.s3),
            decoration: BoxDecoration(
              color: c.surfaceSoft,
              borderRadius: BorderRadius.circular(IdRadius.lg),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _MoneyStat(
                    label: l10n.orderTotalLabel,
                    value: formatRupees(order.totalPaise),
                  ),
                ),
                Expanded(
                  child: _MoneyStat(
                    label: l10n.orderPaidLabel,
                    value: formatRupees(order.paidPaise),
                    valueColor: order.paidPaise > 0 ? c.success : null,
                  ),
                ),
                Expanded(
                  child: _MoneyStat(
                    label: l10n.orderDueLabel,
                    value: formatRupees(order.amountDuePaise),
                    valueColor: order.amountDuePaise > 0 ? c.warning : null,
                  ),
                ),
              ],
            ),
          ),
          if (showRefundDue) ...[
            const SizedBox(height: IdSpace.s3),
            _CalloutBanner(
              tone: StatusTone.warning,
              text: l10n.orderRefundDueBanner(
                formatRupees(order.paidPaise),
                formatRupees(refundable),
              ),
            ),
          ],
          if (showDuesAfterDelivery) ...[
            const SizedBox(height: IdSpace.s3),
            _CalloutBanner(
              tone: StatusTone.warning,
              text: l10n.orderDuesAfterDeliveryBanner(
                formatRupees(order.amountDuePaise),
              ),
            ),
          ],
          if (order.duesWaivedAt != null) ...[
            const SizedBox(height: IdSpace.s3),
            _CalloutBanner(
              tone: StatusTone.neutral,
              text: l10n.orderDuesWaivedBanner(
                formatIstDate(order.duesWaivedAt!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 2. Customer card: name, formatted phone, and Call button (`tel:`).
class OrderCustomerCard extends ConsumerWidget {
  const OrderCustomerCard({super.key, required this.order});

  final OrderDto order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final customer = order.customer;
    final tel = buildTelUri(customer?.phone);

    return _SectionCard(
      title: l10n.orderCustomerSection,
      child: customer == null
          ? Text(
              l10n.orderCustomerDeleted,
              style: t.body.copyWith(color: c.textMuted),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (customer.name?.trim().isNotEmpty ?? false)
                            ? customer.name!.trim()
                            : l10n.commonUnnamedCustomer,
                        style: t.title,
                      ),
                      const SizedBox(height: IdSpace.s1),
                      Text(
                        formatPhone(customer.phone, l10n),
                        style: t.body.copyWith(color: c.textMuted),
                      ),
                    ],
                  ),
                ),
                if (tel != null) ...[
                  const SizedBox(width: IdSpace.s3),
                  OutlinedButton.icon(
                    key: const ValueKey<String>('order-detail-call-button'),
                    onPressed: () =>
                        unawaited(ref.read(externalUriLauncherProvider)(tel)),
                    icon: const Icon(Icons.phone_outlined, size: IdSize.iconMd),
                    label: Text(l10n.orderCallButton),
                  ),
                ],
              ],
            ),
    );
  }
}

/// 3. Address card: full address, landmark, and Directions button (`https://www.google.com/maps/search/?api=1&query=...`).
class OrderAddressCard extends ConsumerWidget {
  const OrderAddressCard({super.key, required this.order});

  final OrderDto order;

  bool get _isDeliveryLeg =>
      order.status == OrderStatus.readyForDelivery ||
      order.status == OrderStatus.deliveryAssigned ||
      order.status == OrderStatus.outForDelivery ||
      order.status == OrderStatus.delivered;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final sameAddress =
        order.pickupAddress.formatted == order.deliveryAddress.formatted;
    final primaryAddress = _isDeliveryLeg
        ? order.deliveryAddress
        : order.pickupAddress;

    return _SectionCard(
      title: l10n.orderAddressSection,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AddressBlock(
            address: primaryAddress,
            directionsKey: const ValueKey<String>(
              'order-detail-directions-button',
            ),
            heading: sameAddress
                ? null
                : (_isDeliveryLeg
                      ? l10n.todayLegDelivery
                      : l10n.todayLegPickup),
          ),
          if (!sameAddress) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: IdSpace.s3),
              child: Divider(),
            ),
            _AddressBlock(
              address: _isDeliveryLeg
                  ? order.pickupAddress
                  : order.deliveryAddress,
              heading: _isDeliveryLeg
                  ? l10n.todayLegPickup
                  : l10n.todayLegDelivery,
            ),
          ],
        ],
      ),
    );
  }
}

class _AddressBlock extends ConsumerWidget {
  const _AddressBlock({
    required this.address,
    this.directionsKey,
    this.heading,
  });

  final OrderAddressDto address;
  final Key? directionsKey;
  final String? heading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final landmark = address.landmark?.trim();
    final mapsUri = buildDirectionsUri(address);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (heading != null) ...[
          Text(heading!, style: t.labelSm.copyWith(color: c.textMuted)),
          const SizedBox(height: IdSpace.s1),
        ],
        Wrap(
          spacing: IdSpace.s2,
          runSpacing: IdSpace.s1,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (address.label.trim().isNotEmpty)
              StatusChip(label: address.label.trim()),
          ],
        ),
        if (address.label.trim().isNotEmpty) const SizedBox(height: IdSpace.s2),
        Text(address.formatted, style: t.body),
        if (landmark != null && landmark.isNotEmpty) ...[
          const SizedBox(height: IdSpace.s1),
          Text(
            l10n.orderLandmarkPrefix(landmark),
            style: t.caption.copyWith(color: c.textMuted),
          ),
        ],
        const SizedBox(height: IdSpace.s3),
        OutlinedButton.icon(
          key: directionsKey,
          onPressed: () =>
              unawaited(ref.read(externalUriLauncherProvider)(mapsUri)),
          icon: const Icon(Icons.directions_outlined, size: IdSize.iconMd),
          label: Text(l10n.orderDirectionsButton),
        ),
      ],
    );
  }
}

/// 4. Schedule card: pickup & delivery slots, turnaround, and booking/cancellation notes.
class OrderScheduleCard extends StatelessWidget {
  const OrderScheduleCard({super.key, required this.order});

  final OrderDto order;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final turnaround = order.turnaroundHours;
    final instructions = order.instructions?.trim();
    final areaOverride = order.areaOverrideReason?.trim();
    final capacityOverride = order.capacityOverrideReason?.trim();
    final cancelReason = order.cancelReason?.trim();

    return _SectionCard(
      title: l10n.orderScheduleSection,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FieldRow(
            label: l10n.todayLegPickup,
            value:
                '${formatCalendarDate(order.pickupDate)}, ${order.pickupSlotLabel}',
          ),
          const SizedBox(height: IdSpace.s3),
          _FieldRow(
            label: l10n.todayLegDelivery,
            value:
                '${formatCalendarDate(order.deliveryDate)}, ${order.deliverySlotLabel}',
          ),
          if (turnaround != null) ...[
            const SizedBox(height: IdSpace.s3),
            _FieldRow(
              label: l10n.orderTurnaroundLabel,
              value: order.isExpress
                  ? l10n.orderTurnaroundExpressValue('$turnaround')
                  : l10n.orderTurnaroundStandardValue('$turnaround'),
            ),
          ],
          if (order.deliveryTooSoon == true) ...[
            const SizedBox(height: IdSpace.s3),
            _CalloutBanner(
              tone: StatusTone.warning,
              text: l10n.orderDeliveryTooSoonWarning,
            ),
          ],
          if (instructions != null && instructions.isNotEmpty) ...[
            const SizedBox(height: IdSpace.s3),
            _FieldRow(label: l10n.orderInstructionsLabel, value: instructions),
          ],
          if (areaOverride != null && areaOverride.isNotEmpty) ...[
            const SizedBox(height: IdSpace.s3),
            _FieldRow(label: l10n.orderAreaOverrideLabel, value: areaOverride),
          ],
          if (capacityOverride != null && capacityOverride.isNotEmpty) ...[
            const SizedBox(height: IdSpace.s3),
            _FieldRow(
              label: l10n.orderCapacityOverrideLabel,
              value: capacityOverride,
            ),
          ],
          if (cancelReason != null && cancelReason.isNotEmpty) ...[
            const SizedBox(height: IdSpace.s3),
            _FieldRow(label: l10n.orderCancelReasonLabel, value: cancelReason),
          ],
        ],
      ),
    );
  }
}

/// 5. Items card: line items with prices and bill breakdown.
class OrderItemsCard extends StatelessWidget {
  const OrderItemsCard({super.key, required this.order});

  final OrderDto order;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final summary = formatQuantitySummary(order.items, l10n);
    final latestAdj = (order.adjustments?.isNotEmpty ?? false)
        ? order.adjustments!.first
        : null;

    return _SectionCard(
      title: summary.isEmpty
          ? l10n.orderItemsSection
          : '${l10n.orderItemsSection} · $summary',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (latestAdj != null) ...[
            _CalloutBanner(
              tone: latestAdj.status == AdjustmentStatus.pendingCustomer
                  ? StatusTone.warning
                  : StatusTone.info,
              text:
                  '${_adjustmentTitle(latestAdj.status, l10n)} · '
                  '${formatRupees(latestAdj.oldTotalPaise)} → '
                  '${formatRupees(latestAdj.newTotalPaise)} (${latestAdj.reason})',
            ),
            const SizedBox(height: IdSpace.s3),
          ],
          for (final (i, item) in order.items.indexed) ...[
            if (i > 0) const SizedBox(height: IdSpace.s3),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: t.body.copyWith(fontWeight: FontWeight.w500),
                      ),
                      Text(
                        '${item.quantity} × ${formatRupees(item.unitPricePaise)}',
                        style: t.caption.copyWith(color: c.textMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: IdSpace.s2),
                Text(
                  formatRupees(item.lineTotalPaise),
                  style: t.body.copyWith(fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: IdSpace.s3),
            child: Divider(),
          ),
          _BillLine(
            label: l10n.orderSubtotalLabel,
            value: formatRupees(order.subtotalPaise),
          ),
          if (order.discountPaise > 0) ...[
            const SizedBox(height: IdSpace.s2),
            _BillLine(
              label: (order.promoCode?.trim().isNotEmpty ?? false)
                  ? l10n.orderDiscountWithPromoLabel(order.promoCode!.trim())
                  : l10n.orderDiscountLabel,
              value: '− ${formatRupees(order.discountPaise)}',
            ),
          ],
          const SizedBox(height: IdSpace.s2),
          _BillLine(
            label: order.travelChargeKept && order.deliveryFeePaise > 0
                ? l10n.orderTravelChargeKeptLabel
                : l10n.orderTravelChargeLabel,
            value: formatTravelCharge(order.deliveryFeePaise, l10n),
          ),
          if (order.isExpress) ...[
            const SizedBox(height: IdSpace.s2),
            _BillLine(
              label: l10n.orderExpressChargeLabel,
              value: formatRupees(order.expressFeePaise),
            ),
          ],
          const SizedBox(height: IdSpace.s2),
          _BillLine(
            label: l10n.orderTotalLabel,
            value: formatRupees(order.totalPaise),
            strong: true,
          ),
        ],
      ),
    );
  }

  static String _adjustmentTitle(
    AdjustmentStatus status,
    AppLocalizations l10n,
  ) {
    return switch (status) {
      AdjustmentStatus.pendingCustomer => l10n.orderPriceApprovalPending,
      AdjustmentStatus.approved => l10n.orderPriceApprovalApproved,
      AdjustmentStatus.declined => l10n.orderPriceApprovalDeclined,
      AdjustmentStatus.expired ||
      AdjustmentStatus.$unknown => l10n.orderPriceApprovalExpired,
    };
  }
}

/// 6. Care note card: customer's workshop note and attached care photos.
class OrderCareNoteCard extends StatelessWidget {
  const OrderCareNoteCard({super.key, required this.order});

  final OrderDto order;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final note = order.careNote?.trim();

    return _SectionCard(
      title: l10n.orderCareNoteSection,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.orderCareNoteSubtitle,
            style: t.caption.copyWith(color: c.textMuted),
          ),
          if (note != null && note.isNotEmpty) ...[
            const SizedBox(height: IdSpace.s2),
            Text(note, style: t.body),
          ],
          if (order.carePhotoUrls.isNotEmpty) ...[
            const SizedBox(height: IdSpace.s3),
            _PhotoThumbnailWrap(urls: order.carePhotoUrls),
          ],
        ],
      ),
    );
  }
}

/// 7. Intake card: counted pieces, note, and pickup photo thumbnails.
class OrderIntakeCard extends StatelessWidget {
  const OrderIntakeCard({super.key, required this.intake});

  final OrderIntakeDto intake;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final when = formatIstDateTime(intake.recordedAt);
    final staffName = intake.recordedBy?.name?.trim();
    final recordedValue = (staffName != null && staffName.isNotEmpty)
        ? l10n.orderIntakeRecordedBy(when, staffName)
        : when;
    final note = intake.note?.trim();

    return _SectionCard(
      title: l10n.orderIntakeSection,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FieldRow(
            label: l10n.orderIntakePiecesLabel,
            value: '${intake.count}',
          ),
          const SizedBox(height: IdSpace.s3),
          _FieldRow(label: l10n.orderIntakeRecordedLabel, value: recordedValue),
          if (note != null && note.isNotEmpty) ...[
            const SizedBox(height: IdSpace.s3),
            _FieldRow(label: l10n.orderIntakeNoteLabel, value: note),
          ],
          if (intake.photoUrls.isNotEmpty) ...[
            const SizedBox(height: IdSpace.s3),
            _PhotoThumbnailWrap(urls: intake.photoUrls),
          ],
        ],
      ),
    );
  }
}

/// Optional delivery proof photos card when handover photos exist on `order.delivery`.
class OrderDeliveryPhotosCard extends StatelessWidget {
  const OrderDeliveryPhotosCard({super.key, required this.delivery});

  final OrderDeliveryDto delivery;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final first = delivery.photos.first;
    final when = formatIstDateTime(first.takenAt);
    final staff = first.takenBy?.name?.trim();
    final recorded = (staff != null && staff.isNotEmpty)
        ? l10n.orderIntakeRecordedBy(when, staff)
        : when;

    return _SectionCard(
      title: l10n.orderDeliveryPhotosSection,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            recorded,
            style: context.text.caption.copyWith(
              color: context.colors.textMuted,
            ),
          ),
          const SizedBox(height: IdSpace.s3),
          _PhotoThumbnailWrap(urls: [for (final p in delivery.photos) p.url]),
        ],
      ),
    );
  }
}

/// 8. Payments card: method, paid/due/refunded totals, status badges, payments (with UPI_SHOP confirm/reject), and refunds.
class OrderPaymentsCard extends ConsumerWidget {
  const OrderPaymentsCard({super.key, required this.order});

  final OrderDto order;

  Future<void> _handleConfirmUpi(
    BuildContext context,
    WidgetRef ref,
    PaymentDto payment,
  ) async {
    final confirmed = await showConfirmUpiDialog(
      context,
      order: order,
      payment: payment,
    );
    if (confirmed == null) return;
    ref
      ..invalidate(orderPaymentsProvider(order.id))
      ..invalidate(todayBoardProvider)
      ..invalidate(ordersListProvider)
      ..invalidate(paymentsLedgerProvider)
      ..invalidate(duesSummaryProvider)
      ..invalidate(duesListProvider);
    await ref.read(orderDetailProvider(order.id).notifier).refresh();
    if (!context.mounted) return;
    final l10n = context.l10n;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            l10n.upiConfirmedSnack(
              formatRupees(payment.amountPaise),
              order.orderNumber,
            ),
          ),
        ),
      );
  }

  Future<void> _handleRejectUpi(
    BuildContext context,
    WidgetRef ref,
    PaymentDto payment,
  ) async {
    final rejected = await showRejectUpiDialog(
      context,
      order: order,
      payment: payment,
    );
    if (rejected == null) return;
    ref
      ..invalidate(orderPaymentsProvider(order.id))
      ..invalidate(todayBoardProvider)
      ..invalidate(ordersListProvider)
      ..invalidate(paymentsLedgerProvider)
      ..invalidate(duesSummaryProvider)
      ..invalidate(duesListProvider);
    await ref.read(orderDetailProvider(order.id).notifier).refresh();
    if (!context.mounted) return;
    final l10n = context.l10n;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(l10n.upiRejectedSnack(order.orderNumber))),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final asyncDetailedPayments = ref.watch(orderPaymentsProvider(order.id));
    final detailedPayments = switch (asyncDetailedPayments) {
      AsyncData<List<PaymentDto>?>(:final value) => value,
      _ => null,
    };
    final shownDetailedPayments = detailedPayments
        ?.where(
          (p) =>
              p.status == PaymentRecordStatus.captured ||
              p.status == PaymentRecordStatus.refunded ||
              p.provider == PaymentProvider.upiShop,
        )
        .toList(growable: false);
    final fallbackPayments = order.payments ?? const <OrderPaymentDto>[];
    final refunds = order.refunds ?? const <RefundDto>[];
    final (payStatusLabel, payStatusTone) = _paymentStatusChip(
      order.paymentStatus,
      l10n,
    );
    final dueLabel = switch (order.dueState) {
      DueState.payAtDelivery => l10n.dueStatePayAtDelivery,
      DueState.dueAfterDelivery => l10n.dueStateAfterDelivery,
      DueState.none || DueState.$unknown => null,
    };

    return _SectionCard(
      title: l10n.orderPaymentsSection,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _FieldRow(
                  label: l10n.orderPaymentMethodLabel,
                  value: order.paymentMethod == PaymentMethod.cod
                      ? l10n.paymentMethodCod
                      : l10n.paymentMethodOnline,
                ),
              ),
              Expanded(
                child: _FieldRow(
                  label: l10n.orderPaidLabel,
                  value: formatRupees(order.paidPaise),
                ),
              ),
              Expanded(
                child: _FieldRow(
                  label: l10n.orderDueLabel,
                  value: formatRupees(order.amountDuePaise),
                ),
              ),
            ],
          ),
          if (order.refundedPaise > 0 || refunds.isNotEmpty) ...[
            const SizedBox(height: IdSpace.s3),
            _FieldRow(
              label: l10n.orderRefundedLabel,
              value: formatRupees(order.refundedPaise),
            ),
          ],
          const SizedBox(height: IdSpace.s3),
          Wrap(
            spacing: IdSpace.s2,
            runSpacing: IdSpace.s2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusChip(label: payStatusLabel, tone: payStatusTone),
              if (dueLabel != null)
                StatusChip(
                  label: dueLabel,
                  tone: order.dueState == DueState.dueAfterDelivery
                      ? StatusTone.danger
                      : StatusTone.neutral,
                ),
            ],
          ),
          if (shownDetailedPayments != null &&
              shownDetailedPayments.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: IdSpace.s3),
              child: Divider(),
            ),
            for (final (i, p) in shownDetailedPayments.indexed) ...[
              if (i > 0) const SizedBox(height: IdSpace.s3),
              _buildDetailedPaymentRow(context, ref, p),
            ],
          ] else if (shownDetailedPayments == null &&
              fallbackPayments.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: IdSpace.s3),
              child: Divider(),
            ),
            for (final (i, p) in fallbackPayments.indexed) ...[
              if (i > 0) const SizedBox(height: IdSpace.s2),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_providerLabel(p.provider, l10n), style: t.body),
                        Text(
                          [
                            formatIstDateTime(p.capturedAt),
                            if (p.reference?.trim().isNotEmpty ?? false)
                              p.reference!.trim(),
                          ].join(' · '),
                          style: t.caption.copyWith(color: c.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    formatRupees(p.amountPaise),
                    style: t.body.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ],
          ],
          if (refunds.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: IdSpace.s3),
              child: Divider(),
            ),
            Text(
              l10n.orderRefundsHeading,
              style: t.labelSm.copyWith(color: c.textMuted),
            ),
            const SizedBox(height: IdSpace.s2),
            for (final (i, r) in refunds.indexed) ...[
              if (i > 0) const SizedBox(height: IdSpace.s2),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_refundMethodLabel(r.method, l10n)} · ${_refundStatusLabel(r.status, l10n)}',
                          style: t.body,
                        ),
                        Text(
                          r.note,
                          style: t.caption.copyWith(color: c.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '−${formatRupees(r.amountPaise)}',
                    style: t.body.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildDetailedPaymentRow(
    BuildContext context,
    WidgetRef ref,
    PaymentDto p,
  ) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final isPendingUpi =
        p.provider == PaymentProvider.upiShop &&
        p.status == PaymentRecordStatus.created;
    final isRejectedUpi =
        p.provider == PaymentProvider.upiShop &&
        p.status == PaymentRecordStatus.failed;
    final rzpId = p.razorpayPaymentId?.trim();
    final refText = p.reference?.trim();
    final rejReason = p.rejectedReason?.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: IdSpace.s2,
                    runSpacing: IdSpace.s1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(_providerLabel(p.provider, l10n), style: t.body),
                      if (isPendingUpi)
                        StatusChip(
                          label: l10n.upiPendingBadge,
                          tone: StatusTone.warning,
                        ),
                      if (isRejectedUpi)
                        StatusChip(
                          label: l10n.upiRejectedBadge,
                          tone: StatusTone.danger,
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      formatIstDateTime(p.createdAt),
                      if (rzpId != null && rzpId.isNotEmpty) rzpId,
                      if (refText != null && refText.isNotEmpty)
                        l10n.upiRefPrefix(refText),
                    ].join(' · '),
                    style: t.caption.copyWith(color: c.textMuted),
                  ),
                  if (isRejectedUpi &&
                      rejReason != null &&
                      rejReason.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      l10n.upiRejectedReasonLine(rejReason),
                      style: t.caption.copyWith(
                        color: c.danger,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: IdSpace.s2),
            Text(
              key: ValueKey<String>('payment-amount-${p.id}'),
              formatRupees(p.amountPaise),
              style: t.body.copyWith(
                fontWeight: FontWeight.w600,
                color: isRejectedUpi ? c.textMuted : c.text,
                decoration: isRejectedUpi ? TextDecoration.lineThrough : null,
              ),
            ),
          ],
        ),
        if (isPendingUpi) ...[
          const SizedBox(height: IdSpace.s2),
          Text(
            l10n.upiPendingHint,
            style: t.caption.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: IdSpace.s2),
          Wrap(
            spacing: IdSpace.s2,
            runSpacing: IdSpace.s2,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: IdSize.touchTarget,
                ),
                child: OutlinedButton.icon(
                  key: ValueKey<String>('payment-confirm-upi-${p.id}'),
                  onPressed: () => unawaited(_handleConfirmUpi(context, ref, p)),
                  icon: const Icon(
                    Icons.check_circle_outline,
                    size: IdSize.iconSm,
                  ),
                  label: Text(l10n.upiConfirmButton),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: IdSize.touchTarget,
                ),
                child: OutlinedButton.icon(
                  key: ValueKey<String>('payment-reject-upi-${p.id}'),
                  style: OutlinedButton.styleFrom(foregroundColor: c.danger),
                  onPressed: () => unawaited(_handleRejectUpi(context, ref, p)),
                  icon: const Icon(Icons.cancel_outlined, size: IdSize.iconSm),
                  label: Text(l10n.upiRejectButton),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  static (String, StatusTone) _paymentStatusChip(
    PaymentStatus status,
    AppLocalizations l10n,
  ) {
    return switch (status) {
      PaymentStatus.paid => (l10n.paymentStatusPaid, StatusTone.success),
      PaymentStatus.partiallyPaid => (
        l10n.paymentStatusPartiallyPaid,
        StatusTone.warning,
      ),
      PaymentStatus.refunded => (
        l10n.paymentStatusRefunded,
        StatusTone.neutral,
      ),
      PaymentStatus.unpaid ||
      PaymentStatus.$unknown => (l10n.paymentStatusUnpaid, StatusTone.warning),
    };
  }

  static String _providerLabel(
    PaymentProvider provider,
    AppLocalizations l10n,
  ) {
    return switch (provider) {
      PaymentProvider.cash => l10n.paymentProviderCash,
      PaymentProvider.upiShop => l10n.paymentProviderUpiShop,
      PaymentProvider.razorpay ||
      PaymentProvider.$unknown => l10n.paymentProviderRazorpay,
    };
  }

  static String _refundMethodLabel(RefundMethod method, AppLocalizations l10n) {
    return switch (method) {
      RefundMethod.cash => l10n.paymentProviderCash,
      RefundMethod.bankTransfer => l10n.orderRefundMethodBankTransfer,
      RefundMethod.razorpay ||
      RefundMethod.$unknown => l10n.paymentProviderRazorpay,
    };
  }

  static String _refundStatusLabel(RefundStatus status, AppLocalizations l10n) {
    return switch (status) {
      RefundStatus.pending => l10n.orderRefundStatusPending,
      RefundStatus.processed => l10n.orderRefundStatusProcessed,
      RefundStatus.failed ||
      RefundStatus.$unknown => l10n.orderRefundStatusFailed,
    };
  }
}

/// 9. Delivery code card: 4-digit customer code, lock indicator, or no-code reason.
class OrderDeliveryCodeCard extends StatelessWidget {
  const OrderDeliveryCodeCard({super.key, required this.order});

  final OrderDto order;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final code = order.deliveryCode?.trim();
    final reason = order.deliveredWithoutCodeReason?.trim();
    final isLocked =
        order.deliveryCodeLocked == true &&
        order.status != OrderStatus.delivered;

    return _SectionCard(
      title: l10n.orderDeliveryCodeSection,
      trailing: isLocked
          ? StatusChip(
              label: l10n.orderDeliveryCodeLocked,
              tone: StatusTone.danger,
              icon: Icons.lock_outline,
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (code != null && code.isNotEmpty)
            Semantics(
              label:
                  '${l10n.orderDeliveryCodeSection} ${code.split('').join(' ')}',
              child: Text(
                code,
                style: t.display.copyWith(
                  fontFamily: IdFont.mono,
                  letterSpacing: 6,
                ),
              ),
            ),
          if (isLocked) ...[
            const SizedBox(height: IdSpace.s2),
            Text(
              l10n.orderDeliveryCodeLockedBody,
              style: t.caption.copyWith(color: c.danger),
            ),
          ],
          if (reason != null && reason.isNotEmpty) ...[
            const SizedBox(height: IdSpace.s2),
            Text(
              l10n.orderDeliveredWithoutCodeReason(reason),
              style: t.body.copyWith(color: c.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

/// 10. Timeline card: every status change and edit, oldest first.
class OrderTimelineCard extends StatelessWidget {
  const OrderTimelineCard({super.key, required this.order});

  final OrderDto order;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final events = order.events ?? const <OrderEventDto>[];

    return _SectionCard(
      title: l10n.orderTimelineSection,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, event) in events.indexed) ...[
            if (i > 0) const SizedBox(height: IdSpace.s3),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: c.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: IdSpace.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: IdSpace.s2,
                        runSpacing: IdSpace.s1,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (event.fromStatus == event.toStatus)
                            Text(l10n.orderTimelineEdited, style: t.title)
                          else
                            OrderStatusChip(status: event.toStatus),
                          Text(
                            '${formatIstDateTime(event.createdAt)} · ${_actorLabel(event.actorRole, l10n)}',
                            style: t.caption.copyWith(color: c.textMuted),
                          ),
                        ],
                      ),
                      if (event.note?.trim().isNotEmpty ?? false) ...[
                        const SizedBox(height: IdSpace.s1),
                        Text(
                          event.note!.trim(),
                          style: t.body.copyWith(color: c.textMuted),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static String _actorLabel(Role? role, AppLocalizations l10n) {
    return switch (role) {
      Role.customer => l10n.orderActorCustomer,
      Role.driver => l10n.orderActorPartner,
      Role.admin || Role.superAdmin => l10n.orderActorAdmin,
      null || Role.$unknown => l10n.orderActorAutomatic,
    };
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: context.text.title),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: IdSpace.s2),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: IdSpace.s3),
          child,
        ],
      ),
    );
  }
}

class _MoneyStat extends StatelessWidget {
  const _MoneyStat({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: t.caption.copyWith(color: c.textMuted)),
        const SizedBox(height: 2),
        Text(value, style: t.title.copyWith(color: valueColor ?? c.text)),
      ],
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: t.caption.copyWith(color: c.textMuted)),
        const SizedBox(height: 2),
        Text(value, style: t.body),
      ],
    );
  }
}

class _BillLine extends StatelessWidget {
  const _BillLine({
    required this.label,
    required this.value,
    this.strong = false,
  });

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final style = strong ? t.title : t.body.copyWith(color: c.textMuted);
    final valueStyle = strong ? t.title : t.body;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(child: Text(label, style: style)),
        const SizedBox(width: IdSpace.s2),
        Text(value, style: valueStyle),
      ],
    );
  }
}

class _CalloutBanner extends StatelessWidget {
  const _CalloutBanner({required this.tone, required this.text});

  final StatusTone tone;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg, icon) = switch (tone) {
      StatusTone.warning => (
        c.warningSoft,
        c.warning,
        Icons.warning_amber_rounded,
      ),
      StatusTone.danger => (c.dangerSoft, c.danger, Icons.error_outline),
      StatusTone.info => (c.primarySoft, c.onPrimarySoft, Icons.info_outline),
      _ => (c.surfaceSoft, c.textMuted, Icons.info_outline),
    };

    return Container(
      padding: const EdgeInsets.all(IdSpace.s3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(IdRadius.lg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: IdSize.iconMd, color: fg),
          const SizedBox(width: IdSpace.s2),
          Expanded(
            child: Text(
              text,
              style: context.text.caption.copyWith(
                color: fg,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoThumbnailWrap extends StatelessWidget {
  const _PhotoThumbnailWrap({required this.urls});

  final List<String> urls;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Wrap(
      spacing: IdSpace.s2,
      runSpacing: IdSpace.s2,
      children: [
        for (final url in urls)
          ClipRRect(
            borderRadius: BorderRadius.circular(IdRadius.sm),
            child: Container(
              width: IdSize.thumb,
              height: IdSize.thumb,
              color: c.surfaceSoft,
              child: Image.network(
                url,
                width: IdSize.thumb,
                height: IdSize.thumb,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Icon(
                  Icons.photo_outlined,
                  size: IdSize.iconMd,
                  color: c.textMuted,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
