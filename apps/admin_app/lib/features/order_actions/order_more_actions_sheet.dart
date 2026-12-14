import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/order_status_ui.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../delivery/delivery_rules.dart';
import '../delivery/delivery_screen.dart';
import '../pickup/pickup_screen.dart';
import '../order_detail/order_detail_providers.dart';
import '../orders/orders_providers.dart';
import '../today/today_providers.dart';
import 'order_action_dialogs.dart';
import 'order_actions_rules.dart';

enum _OrderMenuChoiceKind {
  setStatus,
  deliverWithDues,
  recordCash,
  recordUpi,
  refund,
  waiveDues,
  cancel,
}

@immutable
class _OrderMenuChoice {
  const _OrderMenuChoice(this.kind, {this.targetStatus});

  final _OrderMenuChoiceKind kind;
  final OrderStatus? targetStatus;
}

/// AppBar button on `OrderDetailScreen` opening the "More actions" bottom sheet.
class OrderMoreActionsButton extends ConsumerWidget {
  const OrderMoreActionsButton({super.key, required this.order});

  final OrderDto order;

  Future<void> _openSheet(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final choice = await showModalBottomSheet<_OrderMenuChoice>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _OrderMoreActionsSheet(order: order),
    );
    if (choice == null || !context.mounted) return;

    final notifier = ref.read(orderDetailProvider(order.id).notifier);
    final messenger = ScaffoldMessenger.maybeOf(context);

    void showSnack(String text) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
    }

    Future<void> refreshAll([OrderDto? updated]) async {
      if (updated != null) {
        await notifier.applyUpdatedOrder(updated);
      } else {
        await notifier.refresh();
        ref
          ..invalidate(todayBoardProvider)
          ..invalidate(ordersListProvider);
      }
    }

    switch (choice.kind) {
      case _OrderMenuChoiceKind.setStatus:
        final target = choice.targetStatus!;
        // Picked up needs photos and the piece count, like the main next-step button.
        if (target == OrderStatus.pickedUp) {
          final updated = await Navigator.of(
            context,
            rootNavigator: true,
          ).push<OrderDto?>(
            MaterialPageRoute<OrderDto?>(
              fullscreenDialog: true,
              settings: const RouteSettings(name: '/orders/:id/pickup'),
              builder: (_) =>
                  PickupScreen(orderId: order.id, initialOrder: order),
            ),
          );
          if (updated != null) {
            await refreshAll(updated);
          }
          return;
        }
        if (target == OrderStatus.delivered) {
          final updated = await Navigator.of(
            context,
            rootNavigator: true,
          ).push<OrderDto?>(
            MaterialPageRoute<OrderDto?>(
              fullscreenDialog: true,
              settings: const RouteSettings(name: '/orders/:id/deliver'),
              builder: (_) =>
                  DeliveryScreen(orderId: order.id, initialOrder: order),
            ),
          );
          if (updated != null) {
            await refreshAll(updated);
          }
          return;
        }
        final updated = await showSetOrderStatusDialog(
          context,
          order: order,
          targetStatus: target,
        );
        if (updated != null) {
          await refreshAll(updated);
          showSnack(l10n.orderActionStatusUpdatedSnack(updated.orderNumber));
        }

      case _OrderMenuChoiceKind.deliverWithDues:
        final updated = await Navigator.of(
          context,
          rootNavigator: true,
        ).push<OrderDto?>(
          MaterialPageRoute<OrderDto?>(
            fullscreenDialog: true,
            settings: const RouteSettings(name: '/orders/:id/deliver'),
            builder: (_) => DeliveryScreen(
              orderId: order.id,
              initialOrder: order,
              initialPaymentChoice: DeliveryPaymentChoice.unpaid,
            ),
          ),
        );
        if (updated != null) {
          await refreshAll(updated);
        }

      case _OrderMenuChoiceKind.recordCash:
        final recorded = await showRecordCashDialog(context, order: order);
        if (recorded) {
          await refreshAll();
          showSnack(l10n.orderCashRecordedSnack);
        }

      case _OrderMenuChoiceKind.recordUpi:
        final recorded = await showRecordUpiDialog(context, order: order);
        if (recorded) {
          await refreshAll();
          showSnack(l10n.orderUpiRecordedSnack);
        }

      case _OrderMenuChoiceKind.refund:
        final result = await showRefundOrderDialog(context, order: order);
        if (result != null) {
          await refreshAll(result.updated);
          showSnack(
            l10n.orderRefundSuccessSnack(formatRupees(result.amountPaise)),
          );
        }

      case _OrderMenuChoiceKind.waiveDues:
        final dueBefore = formatRupees(order.amountDuePaise);
        final updated = await showWaiveDuesDialog(context, order: order);
        if (updated != null) {
          await refreshAll(updated);
          showSnack(l10n.orderWaiveSuccessSnack(dueBefore, updated.orderNumber));
        }

      case _OrderMenuChoiceKind.cancel:
        final updated = await showCancelOrderDialog(context, order: order);
        if (updated != null) {
          await refreshAll(updated);
          showSnack(l10n.orderCancelledSnack(updated.orderNumber));
        }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      key: const ValueKey<String>('order-detail-more-actions-button'),
      tooltip: context.l10n.orderMoreActionsTooltip,
      icon: const Icon(Icons.more_vert, size: IdSize.iconLg),
      onPressed: () => unawaited(_openSheet(context, ref)),
    );
  }
}

class _OrderMoreActionsSheet extends StatelessWidget {
  const _OrderMoreActionsSheet({required this.order});

  final OrderDto order;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    final statuses = allowedMenuStatuses(order);
    final rows = <Widget>[
      for (final status in statuses)
        IdListRow(
          key: ValueKey<String>('order-action-status-${status.toJson()}'),
          icon: Icons.swap_horiz,
          label: l10n.orderActionMoveToStatus(
            orderStatusPresentation(status, l10n).$1,
          ),
          onTap: () => Navigator.of(context).pop(
            _OrderMenuChoice(
              _OrderMenuChoiceKind.setStatus,
              targetStatus: status,
            ),
          ),
        ),
      if (canDeliverWithDues(order))
        IdListRow(
          key: const ValueKey<String>('order-action-deliver-with-dues'),
          icon: Icons.account_balance_wallet_outlined,
          label: l10n.orderActionDeliverWithDues,
          onTap: () => Navigator.of(context).pop(
            const _OrderMenuChoice(_OrderMenuChoiceKind.deliverWithDues),
          ),
        ),
      if (canRecordOrderPayment(order)) ...[
        IdListRow(
          key: const ValueKey<String>('order-action-record-cash'),
          icon: Icons.payments_outlined,
          label: l10n.orderActionRecordCash,
          value: formatRupees(order.amountDuePaise),
          onTap: () => Navigator.of(context).pop(
            const _OrderMenuChoice(_OrderMenuChoiceKind.recordCash),
          ),
        ),
        IdListRow(
          key: const ValueKey<String>('order-action-record-upi'),
          icon: Icons.qr_code_2_outlined,
          label: l10n.orderActionRecordUpi,
          value: formatRupees(order.amountDuePaise),
          onTap: () => Navigator.of(context).pop(
            const _OrderMenuChoice(_OrderMenuChoiceKind.recordUpi),
          ),
        ),
      ],
      if (canRefundOrder(order))
        IdListRow(
          key: const ValueKey<String>('order-action-refund'),
          icon: Icons.undo,
          label: l10n.orderActionRefund,
          value: formatRupees(order.refundablePaise ?? 0),
          onTap: () => Navigator.of(context).pop(
            const _OrderMenuChoice(_OrderMenuChoiceKind.refund),
          ),
        ),
      if (canWaiveOrderDues(order))
        IdListRow(
          key: const ValueKey<String>('order-action-waive-dues'),
          icon: Icons.money_off_csred_outlined,
          label: l10n.orderActionWaiveDues,
          destructive: true,
          onTap: () => Navigator.of(context).pop(
            const _OrderMenuChoice(_OrderMenuChoiceKind.waiveDues),
          ),
        ),
      if (canCancelOrder(order))
        IdListRow(
          key: const ValueKey<String>('order-action-cancel'),
          icon: Icons.cancel_outlined,
          label: l10n.orderActionCancelOrder,
          destructive: true,
          onTap: () => Navigator.of(context).pop(
            const _OrderMenuChoice(_OrderMenuChoiceKind.cancel),
          ),
        ),
    ];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          IdSpace.s4,
          0,
          IdSpace.s4,
          IdSpace.s5,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: IdSpace.s2),
              child: Text(
                '${l10n.orderMoreActionsTitle} · ${order.orderNumber}',
                style: t.titleLg,
              ),
            ),
            const SizedBox(height: IdSpace.s2),
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: IdSpace.s4),
                child: Text(
                  l10n.orderMoreActionsNone,
                  style: t.body.copyWith(color: c.textMuted),
                ),
              )
            else
              IdListGroup(children: rows),
          ],
        ),
      ),
    );
  }
}
