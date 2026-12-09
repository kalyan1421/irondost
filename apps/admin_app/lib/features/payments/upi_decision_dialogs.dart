import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../l10n/l10n.dart';
import '../order_actions/order_actions_rules.dart';
import 'payments_repository.dart';

/// Confirmation dialog for capturing a pending `UPI_SHOP` payment (`POST /v1/admin/payments/{id}/confirm-upi`).
Future<PaymentDto?> showConfirmUpiDialog(
  BuildContext context, {
  required OrderDto order,
  required PaymentDto payment,
}) {
  return showDialog<PaymentDto?>(
    context: context,
    builder: (_) => _ConfirmUpiDialog(order: order, payment: payment),
  );
}

/// Dialog for rejecting a pending `UPI_SHOP` payment with a required `3–300` character reason
/// (`POST /v1/admin/payments/{id}/reject-upi`).
Future<PaymentDto?> showRejectUpiDialog(
  BuildContext context, {
  required OrderDto order,
  required PaymentDto payment,
}) {
  return showDialog<PaymentDto?>(
    context: context,
    builder: (_) => _RejectUpiDialog(order: order, payment: payment),
  );
}

class _UpiDialogErrorBanner extends StatelessWidget {
  const _UpiDialogErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(IdSpace.s3),
        decoration: BoxDecoration(
          color: c.dangerSoft,
          borderRadius: BorderRadius.circular(IdRadius.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, size: IdSize.iconMd, color: c.danger),
            const SizedBox(width: IdSpace.s2),
            Expanded(
              child: Text(
                message,
                style: context.text.caption.copyWith(
                  color: c.danger,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfirmUpiDialog extends ConsumerStatefulWidget {
  const _ConfirmUpiDialog({required this.order, required this.payment});

  final OrderDto order;
  final PaymentDto payment;

  @override
  ConsumerState<_ConfirmUpiDialog> createState() => _ConfirmUpiDialogState();
}

class _ConfirmUpiDialogState extends ConsumerState<_ConfirmUpiDialog> {
  bool _submitting = false;
  String? _error;

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final confirmed = await ref
          .read(paymentsRepositoryProvider)
          .confirmUpi(widget.payment.id);
      if (!mounted) return;
      Navigator.of(context).pop(confirmed);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = ApiFailure.from(error).userMessage(context.l10n);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final amountText = formatRupees(widget.payment.amountPaise);

    return AlertDialog(
      title: Text(
        l10n.upiConfirmDialogTitle(amountText, widget.order.orderNumber),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.upiConfirmDialogBody),
            if (_error != null) ...[
              const SizedBox(height: IdSpace.s3),
              _UpiDialogErrorBanner(message: _error!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('upi-confirm-dialog-submit'),
          onPressed: _submitting ? null : () => unawaited(_submit()),
          child: Text(l10n.upiConfirmSubmitButton),
        ),
      ],
    );
  }
}

class _RejectUpiDialog extends ConsumerStatefulWidget {
  const _RejectUpiDialog({required this.order, required this.payment});

  final OrderDto order;
  final PaymentDto payment;

  @override
  ConsumerState<_RejectUpiDialog> createState() => _RejectUpiDialogState();
}

class _RejectUpiDialogState extends ConsumerState<_RejectUpiDialog> {
  final TextEditingController _reasonController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !isValidOrderReason(_reasonController.text)) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final rejected = await ref
          .read(paymentsRepositoryProvider)
          .rejectUpi(
            paymentId: widget.payment.id,
            reason: _reasonController.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop(rejected);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = ApiFailure.from(error).userMessage(context.l10n);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final reasonValid = isValidOrderReason(_reasonController.text);

    return AlertDialog(
      title: Text(l10n.upiRejectDialogTitle(widget.order.orderNumber)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.upiRejectDialogBody),
            const SizedBox(height: IdSpace.s3),
            Text(
              l10n.upiRejectReasonLabel,
              style: t.labelSm.copyWith(color: c.text),
            ),
            const SizedBox(height: IdSpace.s1),
            TextField(
              key: const ValueKey<String>('upi-reject-reason-input'),
              controller: _reasonController,
              enabled: !_submitting,
              maxLines: 3,
              maxLength: orderActionReasonMaxLength,
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(
                hintText: l10n.upiRejectReasonHint,
                helperText: l10n.deliveryReasonHelper,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: IdSpace.s3),
              _UpiDialogErrorBanner(message: _error!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('upi-reject-dialog-submit'),
          style: FilledButton.styleFrom(
            backgroundColor: c.danger,
            foregroundColor: c.surface,
          ),
          onPressed: _submitting || !reasonValid
              ? null
              : () => unawaited(_submit()),
          child: Text(l10n.upiRejectSubmitButton),
        ),
      ],
    );
  }
}
