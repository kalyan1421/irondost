import 'package:flutter/material.dart';

import '../../core/order_status_ui.dart';
import '../../design/theme.dart';
import '../../l10n/l10n.dart';

/// Opens the G34 placeholder bottom sheet for pickup-with-photos or delivery-with-code/photo.
/// Sends NO API request.
Future<void> showDeferredNextStepSheet(
  BuildContext context,
  OrderNextStepSpec step,
) {
  final l10n = context.l10n;
  final message = step.deferredSheetMessage(l10n);
  return showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      final c = sheetContext.colors;
      final t = sheetContext.text;
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            IdSpace.s5,
            IdSpace.s2,
            IdSpace.s5,
            IdSpace.s5,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(l10n.orderNextUpdateSheetTitle, style: t.titleLg),
              ),
              const SizedBox(height: IdSpace.s2),
              Text(message, style: t.body.copyWith(color: c.textMuted)),
              const SizedBox(height: IdSpace.s5),
              FilledButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: Text(l10n.commonClose),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Asks confirmation before executing one of the simple forward status steps
/// (`Mark order #123 at workshop?`, `Mark order #123 ready?`, `Mark order #123 out for delivery?`).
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
