import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/money.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/slot_picker.dart';
import '../../l10n/l10n.dart';
import 'order_repository.dart';
import 'orders_list.dart';

/// Why customers cancel, as the design lists them. Optional: the order can be cancelled without one.
/// These English words are what the API stores (the team reads them); the sheet shows [cancelReasonLabel].
const cancelReasons = [
  "I won't be at home", // l10n-ignore: sent to the API; shown via cancelReasonLabel
  'I booked by mistake', // l10n-ignore: sent to the API; shown via cancelReasonLabel
  "The time doesn't suit me", // l10n-ignore: sent to the API; shown via cancelReasonLabel
  'Something else', // l10n-ignore: sent to the API; shown via cancelReasonLabel
];

/// [cancelReasons][index] in the language on screen.
String cancelReasonLabel(AppLocalizations l10n, int index) => [
  l10n.cancelOrderReasonNotHome,
  l10n.cancelOrderReasonMistake,
  l10n.cancelOrderReasonTime,
  l10n.cancelOrderReasonOther,
][index];

/// Whether an order can still be cancelled by the customer: until the clothes are picked up.
bool canCancel(OrderDto o) =>
    o.status == OrderStatus.pending || o.status == OrderStatus.pickupAssigned;

/// Why a cancel did not go through, in words for the customer.
String cancelFailureText(ApiFailure e) {
  if (e.isConnectivity) {
    return appStrings.cancelOrderErrorOffline;
  }
  if (e.code == 'INVALID_TRANSITION') {
    return appStrings.cancelOrderErrorPickedUp;
  }
  return appStrings.cancelOrderErrorGeneric;
}

/// How the cancel sheet ended.
enum CancelSheetResult {
  /// Closed, or Keep order: nothing changed.
  kept,

  /// The order was cancelled.
  cancelled,

  /// The customer chose to change the time instead: open the reschedule screen.
  reschedule,
}

/// The reasons ("I won't be at home", "The time doesn't suit me") that a new time solves better than cancelling.
bool _timeIsTheProblem(String? reason) => reason == cancelReasons[0] || reason == cancelReasons[2];

/// "Cancel this order?"
Future<CancelSheetResult> showCancelSheet(BuildContext context, OrderDto order) async {
  final result = await showModalBottomSheet<CancelSheetResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _CancelSheet(order: order),
  );
  return result ?? CancelSheetResult.kept;
}

class _CancelSheet extends ConsumerStatefulWidget {
  const _CancelSheet({required this.order});
  final OrderDto order;

  @override
  ConsumerState<_CancelSheet> createState() => _CancelSheetState();
}

class _CancelSheetState extends ConsumerState<_CancelSheet> {
  String? _reason;
  bool _cancelling = false;
  String? _error;

  Future<void> _cancel() async {
    setState(() {
      _cancelling = true;
      _error = null;
    });
    final id = widget.order.id;
    // The sheet can be closed while the request runs; the container outlives it.
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await container.read(orderRepositoryProvider).cancel(id, reason: _reason);
      container.invalidate(orderProvider(id));
      refreshOrdersIn(container);
      if (mounted) Navigator.pop(context, CancelSheetResult.cancelled);
    } on ApiFailure catch (e) {
      // A refusal means the order moved on: show it as it is now.
      if (e.code == 'INVALID_TRANSITION') container.invalidate(orderProvider(id));
      if (mounted) {
        setState(() {
          _cancelling = false;
          _error = cancelFailureText(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final o = widget.order;
    final paid = o.paidPaise > 0;
    final l10n = context.l10n;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          IdSpace.s4,
          0,
          IdSpace.s4,
          IdSpace.s4,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(l10n.cancelOrderTitle, style: t.titleLg),
            ),
            const SizedBox(height: IdSpace.s1),
            Text(
              l10n.cancelOrderSubtitle,
              style: t.bodyLg.copyWith(color: c.textMuted),
            ),
            const SizedBox(height: IdSpace.s4),
            for (final (i, reason) in cancelReasons.indexed) ...[
              ReasonTile(
                label: cancelReasonLabel(l10n, i),
                selected: _reason == reason,
                onTap: _cancelling
                    ? null
                    : () => setState(
                        () => _reason = _reason == reason ? null : reason,
                      ),
              ),
              const SizedBox(height: IdSpace.s2),
            ],
            const SizedBox(height: IdSpace.s1),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.primarySoft,
                borderRadius: BorderRadius.circular(IdRadius.md),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    paid ? LucideIcons.refreshCw : LucideIcons.circleCheck,
                    size: IdSize.iconMd,
                    color: c.onPrimarySoft,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      paid
                          ? l10n.cancelOrderPaidNote(rupees(o.paidPaise))
                          : l10n.cancelOrderNothingCharged,
                      style: t.body,
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: IdSpace.s3),
              Semantics(
                liveRegion: true,
                child: Text(_error!, style: t.body.copyWith(color: c.danger)),
              ),
            ],
            const SizedBox(height: IdSpace.s4),
            // Not home, or the time does not suit: a new time keeps the order, so that comes first.
            if (o.canReschedule && _timeIsTheProblem(_reason)) ...[
              IdButton(
                label: l10n.cancelOrderRescheduleInstead,
                icon: LucideIcons.calendarClock,
                expand: true,
                onPressed: _cancelling ? null : () => Navigator.pop(context, CancelSheetResult.reschedule),
              ),
              const SizedBox(height: IdSpace.s2),
            ],
            IdButton.danger(
              label: l10n.cancelOrderConfirm,
              expand: true,
              loading: _cancelling,
              onPressed: _cancel,
            ),
            const SizedBox(height: IdSpace.s2),
            IdButton.outline(
              label: l10n.cancelOrderKeep,
              expand: true,
              onPressed: _cancelling
                  ? null
                  : () => Navigator.pop(context, CancelSheetResult.kept),
            ),
          ],
        ),
      ),
    );
  }
}
