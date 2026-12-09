import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/order_status_ui.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../l10n/l10n.dart';
import '../delivery/delivery_rules.dart';
import 'order_actions_repository.dart';
import 'order_actions_rules.dart';

/// Confirmation dialog for changing an order to an allowed [OrderStatus].
Future<OrderDto?> showSetOrderStatusDialog(
  BuildContext context, {
  required OrderDto order,
  required OrderStatus targetStatus,
}) {
  return showDialog<OrderDto?>(
    context: context,
    builder: (_) => _SetStatusDialog(order: order, targetStatus: targetStatus),
  );
}

/// Confirmation dialog for cancelling an order (requires reason; optional `keepTravelCharge` when `deliveryFeePaise > 0`).
Future<OrderDto?> showCancelOrderDialog(
  BuildContext context, {
  required OrderDto order,
}) {
  return showDialog<OrderDto?>(
    context: context,
    builder: (_) => _CancelOrderDialog(order: order),
  );
}

/// Dialog for recording a refund up to `order.refundablePaise` with a customer-visible note.
Future<({OrderDto updated, int amountPaise})?> showRefundOrderDialog(
  BuildContext context, {
  required OrderDto order,
}) {
  return showDialog<({OrderDto updated, int amountPaise})?>(
    context: context,
    builder: (_) => _RefundOrderDialog(order: order),
  );
}

/// Dialog for recording a cash payment up to `order.amountDuePaise`.
Future<bool> showRecordCashDialog(
  BuildContext context, {
  required OrderDto order,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => _RecordCashDialog(order: order),
  );
  return result == true;
}

/// Dialog for recording a captured shop-UPI payment for the full remaining balance due.
Future<bool> showRecordUpiDialog(
  BuildContext context, {
  required OrderDto order,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => _RecordUpiDialog(order: order),
  );
  return result == true;
}

/// Dialog for waiving unpaid post-delivery dues with a required audit reason.
Future<OrderDto?> showWaiveDuesDialog(
  BuildContext context, {
  required OrderDto order,
}) {
  return showDialog<OrderDto?>(
    context: context,
    builder: (_) => _WaiveDuesDialog(order: order),
  );
}

class _DialogErrorBanner extends StatelessWidget {
  const _DialogErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const ValueKey<String>('order-action-error-banner'),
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

class _SetStatusDialog extends ConsumerStatefulWidget {
  const _SetStatusDialog({required this.order, required this.targetStatus});

  final OrderDto order;
  final OrderStatus targetStatus;

  @override
  ConsumerState<_SetStatusDialog> createState() => _SetStatusDialogState();
}

class _SetStatusDialogState extends ConsumerState<_SetStatusDialog> {
  bool _submitting = false;
  String? _error;

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final updated = await ref
          .read(orderActionsRepositoryProvider)
          .setStatus(
            orderId: widget.order.id,
            status: widget.targetStatus,
          );
      if (!mounted) return;
      Navigator.of(context).pop(updated);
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
    final statusLabel = orderStatusPresentation(widget.targetStatus, l10n).$1;

    return AlertDialog(
      title: Text(
        l10n.orderActionSetStatusTitle(widget.order.orderNumber, statusLabel),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.orderConfirmStepBody),
            if (_error != null) ...[
              const SizedBox(height: IdSpace.s3),
              _DialogErrorBanner(message: _error!),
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
          key: const ValueKey<String>('order-action-status-confirm'),
          onPressed: _submitting ? null : () => unawaited(_submit()),
          child: Text(l10n.orderActionSetStatusConfirm),
        ),
      ],
    );
  }
}

class _CancelOrderDialog extends ConsumerStatefulWidget {
  const _CancelOrderDialog({required this.order});

  final OrderDto order;

  @override
  ConsumerState<_CancelOrderDialog> createState() => _CancelOrderDialogState();
}

class _CancelOrderDialogState extends ConsumerState<_CancelOrderDialog> {
  final TextEditingController _reasonController = TextEditingController();
  bool _keepTravel = false;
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
    final canKeepTravel = widget.order.deliveryFeePaise > 0;
    try {
      final updated = await ref
          .read(orderActionsRepositoryProvider)
          .cancelOrder(
            orderId: widget.order.id,
            reason: _reasonController.text.trim(),
            keepTravelCharge: canKeepTravel && _keepTravel,
          );
      if (!mounted) return;
      Navigator.of(context).pop(updated);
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
    final travelPaise = widget.order.deliveryFeePaise.toInt();
    final reasonValid = isValidOrderReason(_reasonController.text);

    return AlertDialog(
      title: Text(l10n.orderCancelDialogTitle(widget.order.orderNumber)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.orderCancelDialogBody),
            const SizedBox(height: IdSpace.s3),
            Text(
              l10n.orderCancelReasonFieldLabel,
              style: t.labelSm.copyWith(color: c.text),
            ),
            const SizedBox(height: IdSpace.s1),
            TextField(
              key: const ValueKey<String>('order-cancel-reason-input'),
              controller: _reasonController,
              enabled: !_submitting,
              maxLines: 3,
              maxLength: orderActionReasonMaxLength,
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(
                hintText: l10n.orderCancelReasonFieldHint,
                helperText: l10n.deliveryReasonHelper,
              ),
            ),
            if (travelPaise > 0) ...[
              const SizedBox(height: IdSpace.s2),
              InkWell(
                key: const ValueKey<String>(
                  'order-cancel-keep-travel-checkbox',
                ),
                borderRadius: BorderRadius.circular(IdRadius.md),
                onTap: _submitting
                    ? null
                    : () => setState(() => _keepTravel = !_keepTravel),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: IdSize.touchTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: IdSpace.s2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: _keepTravel,
                          onChanged: _submitting
                              ? null
                              : (v) =>
                                    setState(() => _keepTravel = v ?? false),
                        ),
                        const SizedBox(width: IdSpace.s2),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.orderCancelKeepTravelTitle(
                                  formatRupees(travelPaise),
                                ),
                                style: t.body.copyWith(
                                  color: c.text,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _keepTravel
                                    ? l10n.orderCancelKeepTravelOnHint(
                                        formatRupees(travelPaise),
                                      )
                                    : l10n.orderCancelKeepTravelOffHint(
                                        formatRupees(travelPaise),
                                      ),
                                style: t.caption.copyWith(color: c.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: IdSpace.s3),
              _DialogErrorBanner(message: _error!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.orderCancelKeepOrderButton),
        ),
        FilledButton(
          key: const ValueKey<String>('order-cancel-confirm-button'),
          style: FilledButton.styleFrom(
            backgroundColor: c.danger,
            foregroundColor: c.surface,
          ),
          onPressed: _submitting || !reasonValid
              ? null
              : () => unawaited(_submit()),
          child: Text(l10n.orderActionCancelOrder),
        ),
      ],
    );
  }
}

class _RefundOrderDialog extends ConsumerStatefulWidget {
  const _RefundOrderDialog({required this.order});

  final OrderDto order;

  @override
  ConsumerState<_RefundOrderDialog> createState() => _RefundOrderDialogState();
}

class _RefundOrderDialogState extends ConsumerState<_RefundOrderDialog> {
  late final TextEditingController _amountController;
  final TextEditingController _noteController = TextEditingController();
  RefundMethod? _pickedMethod;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final refundable = (widget.order.refundablePaise ?? 0).toInt();
    _amountController = TextEditingController(
      text: paiseToRupeeInput(refundable),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    final refundable = (widget.order.refundablePaise ?? 0).toInt();
    final (:hasOnlinePayment, :onlineRefundable) = computeOnlineRefundable(
      widget.order,
    );

    final method =
        _pickedMethod ??
        (hasOnlinePayment && onlineRefundable >= refundable
            ? RefundMethod.razorpay
            : onlineRefundable == 0
            ? RefundMethod.cash
            : null);

    final paise = parseRupeesToPaise(_amountController.text);
    final maxAllowed = method == RefundMethod.razorpay
        ? (onlineRefundable < refundable ? onlineRefundable : refundable)
        : refundable;
    final int? validPaise =
        (paise != null && paise > 0 && paise <= maxAllowed) ? paise : null;

    String? amountError;
    if (_amountController.text.trim().isNotEmpty && validPaise == null) {
      if (method == RefundMethod.razorpay &&
          paise != null &&
          paise > onlineRefundable &&
          paise <= refundable) {
        amountError = l10n.orderRefundOnlineLimitError(
          formatRupees(onlineRefundable),
        );
      } else {
        amountError = l10n.orderRefundAmountLimitError(
          formatRupees(maxAllowed),
        );
      }
    }

    final noteValid = isValidRefundNote(_noteController.text);

    final methods = <({
      RefundMethod value,
      String title,
      String hint,
      bool enabled,
    })>[
      if (hasOnlinePayment)
        (
          value: RefundMethod.razorpay,
          title: l10n.orderRefundMethodRazorpayTitle,
          hint: l10n.orderRefundMethodRazorpayHint,
          enabled: onlineRefundable > 0,
        ),
      (
        value: RefundMethod.cash,
        title: l10n.orderRefundMethodCashTitle,
        hint: l10n.orderRefundMethodCashHint,
        enabled: true,
      ),
      (
        value: RefundMethod.bankTransfer,
        title: l10n.orderRefundMethodBankTitle,
        hint: l10n.orderRefundMethodBankHint,
        enabled: true,
      ),
    ];

    return AlertDialog(
      title: Text(l10n.orderRefundDialogTitle(widget.order.orderNumber)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.orderRefundDialogSubtitle(
                formatRupees(widget.order.paidPaise),
                formatRupees(refundable),
              ),
            ),
            const SizedBox(height: IdSpace.s3),
            Text(
              l10n.orderRefundAmountLabel,
              style: t.labelSm.copyWith(color: c.text),
            ),
            const SizedBox(height: IdSpace.s1),
            TextField(
              key: const ValueKey<String>('order-refund-amount-input'),
              controller: _amountController,
              enabled: !_submitting,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(errorText: amountError),
            ),
            const SizedBox(height: IdSpace.s3),
            Text(
              l10n.orderRefundMethodHeading,
              style: t.labelSm.copyWith(color: c.text),
            ),
            const SizedBox(height: IdSpace.s1),
            for (final m in methods) ...[
              const SizedBox(height: IdSpace.s1),
              _MethodChoiceTile(
                tileKey: ValueKey<String>(
                  'order-refund-method-${m.value.toJson()}',
                ),
                title: m.title,
                hint: m.hint,
                selected: method == m.value,
                enabled: !_submitting && m.enabled,
                onTap: () => setState(() {
                  _pickedMethod = m.value;
                  _error = null;
                }),
              ),
            ],
            const SizedBox(height: IdSpace.s3),
            Text(
              l10n.orderRefundNoteLabel,
              style: t.labelSm.copyWith(color: c.text),
            ),
            const SizedBox(height: IdSpace.s1),
            TextField(
              key: const ValueKey<String>('order-refund-note-input'),
              controller: _noteController,
              enabled: !_submitting,
              maxLines: 3,
              maxLength: refundNoteMaxLength,
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(
                hintText: l10n.orderRefundNoteHint,
                helperText: l10n.orderRefundNoteHelper,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: IdSpace.s3),
              _DialogErrorBanner(message: _error!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.commonClose),
        ),
        FilledButton(
          key: const ValueKey<String>('order-refund-confirm-button'),
          onPressed:
              _submitting || validPaise == null || !noteValid || method == null
              ? null
              : () => unawaited(
                  _submit(amountPaise: validPaise, method: method),
                ),
          child: Text(
            validPaise != null
                ? l10n.orderRefundSubmitButton(formatRupees(validPaise))
                : l10n.orderActionRefund,
          ),
        ),
      ],
    );
  }

  Future<void> _submit({
    required int amountPaise,
    required RefundMethod method,
  }) async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final updated = await ref
          .read(orderActionsRepositoryProvider)
          .createRefund(
            orderId: widget.order.id,
            amountPaise: amountPaise,
            method: method,
            note: _noteController.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop((updated: updated, amountPaise: amountPaise));
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = ApiFailure.from(error).userMessage(context.l10n);
      });
    }
  }
}

class _MethodChoiceTile extends StatelessWidget {
  const _MethodChoiceTile({
    required this.tileKey,
    required this.title,
    required this.hint,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final Key tileKey;
  final String title;
  final String hint;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: Material(
        color: selected ? c.primarySoft : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(IdRadius.md),
          side: BorderSide(color: selected ? c.primary : c.borderStrong),
        ),
        child: InkWell(
          key: tileKey,
          borderRadius: BorderRadius.circular(IdRadius.md),
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: IdSize.touchTarget),
            child: Padding(
              padding: const EdgeInsets.all(IdSpace.s3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    size: IdSize.iconMd,
                    color: selected ? c.primary : c.textMuted,
                  ),
                  const SizedBox(width: IdSpace.s2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: t.body.copyWith(
                            color: enabled ? c.text : c.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hint,
                          style: t.caption.copyWith(color: c.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecordCashDialog extends ConsumerStatefulWidget {
  const _RecordCashDialog({required this.order});

  final OrderDto order;

  @override
  ConsumerState<_RecordCashDialog> createState() => _RecordCashDialogState();
}

class _RecordCashDialogState extends ConsumerState<_RecordCashDialog> {
  late final TextEditingController _amountController;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: paiseToRupeeInput(widget.order.amountDuePaise),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final duePaise = widget.order.amountDuePaise.toInt();
    final paise = parseRupeesToPaise(_amountController.text);
    final int? validPaise =
        (paise != null && paise > 0 && paise <= duePaise) ? paise : null;
    final amountError =
        _amountController.text.trim().isNotEmpty && validPaise == null
        ? l10n.orderCashAmountError(formatRupees(duePaise))
        : null;

    return AlertDialog(
      title: Text(l10n.orderCashDialogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.orderCashDialogSubtitle(
                widget.order.orderNumber,
                formatRupees(duePaise),
              ),
            ),
            const SizedBox(height: IdSpace.s3),
            Text(
              l10n.orderCashAmountLabel,
              style: t.labelSm.copyWith(color: c.text),
            ),
            const SizedBox(height: IdSpace.s1),
            TextField(
              key: const ValueKey<String>('order-cash-amount-input'),
              controller: _amountController,
              enabled: !_submitting,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(errorText: amountError),
            ),
            if (_error != null) ...[
              const SizedBox(height: IdSpace.s3),
              _DialogErrorBanner(message: _error!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.commonClose),
        ),
        FilledButton(
          key: const ValueKey<String>('order-cash-confirm-button'),
          onPressed: _submitting || validPaise == null
              ? null
              : () => unawaited(_submit(validPaise)),
          child: Text(l10n.orderCashSubmitButton),
        ),
      ],
    );
  }

  Future<void> _submit(int amountPaise) async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(orderActionsRepositoryProvider)
          .recordCash(orderId: widget.order.id, amountPaise: amountPaise);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = ApiFailure.from(error).userMessage(context.l10n);
      });
    }
  }
}

class _RecordUpiDialog extends ConsumerStatefulWidget {
  const _RecordUpiDialog({required this.order});

  final OrderDto order;

  @override
  ConsumerState<_RecordUpiDialog> createState() => _RecordUpiDialogState();
}

class _RecordUpiDialogState extends ConsumerState<_RecordUpiDialog> {
  final TextEditingController _referenceController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _referenceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final dueText = formatRupees(widget.order.amountDuePaise);
    final refValid = isValidUpiReference(_referenceController.text);
    final refError = _referenceController.text.trim().isNotEmpty && !refValid
        ? l10n.deliveryUpiReferenceInvalid
        : null;

    return AlertDialog(
      title: Text(l10n.orderUpiDialogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.orderUpiDialogSubtitle(dueText, widget.order.orderNumber)),
            const SizedBox(height: IdSpace.s3),
            Text(
              l10n.deliveryUpiReferenceLabel,
              style: t.labelSm.copyWith(color: c.text),
            ),
            const SizedBox(height: IdSpace.s1),
            TextField(
              key: const ValueKey<String>('order-upi-reference-input'),
              controller: _referenceController,
              enabled: !_submitting,
              maxLength: upiReferenceMaxLength,
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(
                hintText: l10n.deliveryUpiReferenceHint,
                helperText: l10n.deliveryUpiReferenceHelper,
                errorText: refError,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: IdSpace.s3),
              _DialogErrorBanner(message: _error!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.commonClose),
        ),
        FilledButton(
          key: const ValueKey<String>('order-upi-confirm-button'),
          onPressed: _submitting || !refValid
              ? null
              : () => unawaited(_submit()),
          child: Text(l10n.orderUpiSubmitButton(dueText)),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (_submitting || !isValidUpiReference(_referenceController.text)) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(orderActionsRepositoryProvider)
          .recordUpi(
            orderId: widget.order.id,
            reference: _referenceController.text,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = ApiFailure.from(error).userMessage(context.l10n);
      });
    }
  }
}

class _WaiveDuesDialog extends ConsumerStatefulWidget {
  const _WaiveDuesDialog({required this.order});

  final OrderDto order;

  @override
  ConsumerState<_WaiveDuesDialog> createState() => _WaiveDuesDialogState();
}

class _WaiveDuesDialogState extends ConsumerState<_WaiveDuesDialog> {
  final TextEditingController _reasonController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;
    final dueText = formatRupees(widget.order.amountDuePaise);
    final valid = isValidOrderReason(_reasonController.text);

    return AlertDialog(
      title: Text(l10n.orderWaiveDialogTitle(dueText, widget.order.orderNumber)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.orderWaiveDialogBody),
            const SizedBox(height: IdSpace.s3),
            Text(
              l10n.orderWaiveReasonLabel,
              style: t.labelSm.copyWith(color: c.text),
            ),
            const SizedBox(height: IdSpace.s1),
            TextField(
              key: const ValueKey<String>('order-waive-reason-input'),
              controller: _reasonController,
              enabled: !_submitting,
              maxLines: 3,
              maxLength: orderActionReasonMaxLength,
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(
                hintText: l10n.orderWaiveReasonHint,
                helperText: l10n.deliveryReasonHelper,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: IdSpace.s3),
              _DialogErrorBanner(message: _error!),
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
          key: const ValueKey<String>('order-waive-confirm-button'),
          style: FilledButton.styleFrom(
            backgroundColor: c.danger,
            foregroundColor: c.surface,
          ),
          onPressed: _submitting || !valid ? null : () => unawaited(_submit()),
          child: Text(l10n.orderWaiveSubmitButton),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (_submitting || !isValidOrderReason(_reasonController.text)) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final updated = await ref
          .read(orderActionsRepositoryProvider)
          .waiveDues(
            orderId: widget.order.id,
            reason: _reasonController.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = ApiFailure.from(error).userMessage(context.l10n);
      });
    }
  }
}
