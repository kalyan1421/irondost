import 'package:flutter/material.dart';

import '../../core/order_status_ui.dart';
import '../../data/api_client.dart';
import '../../l10n/l10n.dart';
import '../delivery/delivery_screen.dart';
import '../pickup/pickup_screen.dart';

/// Opens the full-screen [PickupScreen] (`Mark picked up`) or [DeliveryScreen] (`Mark delivered`)
/// above any bottom navigation shell, returning the updated [OrderDto] when completed or `null` if cancelled.
Future<OrderDto?> openOrderStepFlow(
  BuildContext context, {
  required OrderStepFlowKind flowKind,
  required String orderId,
  OrderDto? initialOrder,
}) {
  return Navigator.of(context, rootNavigator: true).push<OrderDto?>(
    MaterialPageRoute<OrderDto?>(
      fullscreenDialog: true,
      settings: switch (flowKind) {
        OrderStepFlowKind.pickup => const RouteSettings(
          name: '/orders/:id/pickup',
        ),
        OrderStepFlowKind.delivery => const RouteSettings(
          name: '/orders/:id/deliver',
        ),
      },
      builder: (_) => switch (flowKind) {
        OrderStepFlowKind.pickup => PickupScreen(
          orderId: orderId,
          initialOrder: initialOrder,
        ),
        OrderStepFlowKind.delivery => DeliveryScreen(
          orderId: orderId,
          initialOrder: initialOrder,
        ),
      },
    ),
  );
}

/// Asks confirmation before executing one of the simple forward status steps
/// (`Mark order 123 at workshop?`, `Mark order 123 ready?`, `Mark order 123 out for delivery?`).
Future<bool> confirmSimpleNextStep(
  BuildContext context, {
  required String orderNumber,
  required OrderNextStepSpec step,
}) async {
  final l10n = context.l10n;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(step.confirmTitle(orderNumber, l10n)),
      content: Text(l10n.orderConfirmStepBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('order-next-step-confirm'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(step.buttonLabel(l10n)),
        ),
      ],
    ),
  );
  return confirmed == true;
}
