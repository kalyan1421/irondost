import 'package:flutter/material.dart';

import '../data/api/export.dart';
import '../design/theme.dart';
import '../design/widgets/status_chip.dart';
import '../l10n/l10n.dart';

/// Which G34 flow a deferred next-step button previews in its bottom sheet.
enum DeferredNextStepKind { pickup, delivery }

/// Describes the next lifecycle action available to the admin for an order's current [OrderStatus].
@immutable
class OrderNextStepSpec {
  const OrderNextStepSpec.simple({required this.targetStatus})
    : deferredKind = null;

  const OrderNextStepSpec.deferred(this.deferredKind) : targetStatus = null;

  /// Non-null for simple one-confirm status transitions (`PROCESSING`, `READY_FOR_DELIVERY`, `OUT_FOR_DELIVERY`).
  final OrderStatus? targetStatus;

  /// Non-null for G34 flows (`Mark picked up` and `Mark delivered`) that show a "next update" bottom sheet for now.
  final DeferredNextStepKind? deferredKind;

  bool get isDeferred => deferredKind != null;

  String buttonLabel(AppLocalizations l10n) {
    if (deferredKind == DeferredNextStepKind.pickup) {
      return l10n.orderActionMarkPickedUp;
    }
    if (deferredKind == DeferredNextStepKind.delivery) {
      return l10n.orderActionMarkDelivered;
    }
    return switch (targetStatus) {
      OrderStatus.processing => l10n.orderActionMarkAtWorkshop,
      OrderStatus.readyForDelivery => l10n.orderActionMarkReady,
      OrderStatus.outForDelivery => l10n.orderActionMarkOutForDelivery,
      _ => '',
    };
  }

  /// Formats `"Mark order ID001012 out for delivery?"` (order numbers carry their own prefix).
  String confirmTitle(String orderNumber, AppLocalizations l10n) {
    final displayNumber = orderNumber.trim();
    return switch (targetStatus) {
      OrderStatus.processing => l10n.orderConfirmAtWorkshopTitle(displayNumber),
      OrderStatus.readyForDelivery => l10n.orderConfirmReadyTitle(
        displayNumber,
      ),
      OrderStatus.outForDelivery => l10n.orderConfirmOutForDeliveryTitle(
        displayNumber,
      ),
      _ => displayNumber,
    };
  }

  String deferredSheetMessage(AppLocalizations l10n) {
    return switch (deferredKind) {
      DeferredNextStepKind.pickup => l10n.orderPickupNextUpdateBody,
      DeferredNextStepKind.delivery => l10n.orderDeliveryNextUpdateBody,
      null => '',
    };
  }
}

/// Maps [status] to the next-step button specification, or `null` when terminal (`DELIVERED`, `CANCELLED`).
OrderNextStepSpec? nextStepForOrderStatus(OrderStatus status) {
  return switch (status) {
    OrderStatus.pending || OrderStatus.pickupAssigned =>
      const OrderNextStepSpec.deferred(DeferredNextStepKind.pickup),
    OrderStatus.pickedUp => const OrderNextStepSpec.simple(
      targetStatus: OrderStatus.processing,
    ),
    OrderStatus.processing => const OrderNextStepSpec.simple(
      targetStatus: OrderStatus.readyForDelivery,
    ),
    OrderStatus.readyForDelivery || OrderStatus.deliveryAssigned =>
      const OrderNextStepSpec.simple(targetStatus: OrderStatus.outForDelivery),
    OrderStatus.outForDelivery => const OrderNextStepSpec.deferred(
      DeferredNextStepKind.delivery,
    ),
    OrderStatus.delivered ||
    OrderStatus.cancelled ||
    OrderStatus.$unknown => null,
  };
}

/// Localized display label and semantic [StatusTone] for an [OrderStatus].
(String label, StatusTone tone) orderStatusPresentation(
  OrderStatus status,
  AppLocalizations l10n,
) {
  return switch (status) {
    OrderStatus.pending => (l10n.statusPending, StatusTone.warning),
    OrderStatus.pickupAssigned => (l10n.statusPickupAssigned, StatusTone.info),
    OrderStatus.pickedUp => (l10n.statusPickedUp, StatusTone.info),
    OrderStatus.processing => (l10n.statusProcessing, StatusTone.info),
    OrderStatus.readyForDelivery => (
      l10n.statusReadyForDelivery,
      StatusTone.accent,
    ),
    OrderStatus.deliveryAssigned => (
      l10n.statusDeliveryAssigned,
      StatusTone.accent,
    ),
    OrderStatus.outForDelivery => (
      l10n.statusOutForDelivery,
      StatusTone.accent,
    ),
    OrderStatus.delivered => (l10n.statusDelivered, StatusTone.success),
    OrderStatus.cancelled ||
    OrderStatus.$unknown => (l10n.statusCancelled, StatusTone.neutral),
  };
}

/// Compact status chip for an [OrderStatus] using design tokens.
class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, tone) = orderStatusPresentation(status, context.l10n);
    return StatusChip(label: label, tone: tone);
  }
}

/// Express (next-day) badge matching web `ExpressBadge`, built with design tokens.
class ExpressBadge extends StatelessWidget {
  const ExpressBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsets.symmetric(
        horizontal: IdSpace.s3,
        vertical: IdSpace.s1,
      ),
      decoration: BoxDecoration(
        color: c.offerSoft,
        borderRadius: BorderRadius.circular(IdRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bolt, size: IdSize.iconSm, color: c.warning),
          const SizedBox(width: IdSpace.s1),
          Text(
            context.l10n.commonExpress,
            style: context.text.labelSm.copyWith(color: c.warning),
          ),
        ],
      ),
    );
  }
}
