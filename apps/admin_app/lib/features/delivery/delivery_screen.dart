import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/error_state.dart';
import '../../l10n/l10n.dart';
import '../photos/photo_picker.dart';
import '../photos/photo_strip.dart';
import '../photos/photo_upload_controller.dart';
import '../realtime/realtime.dart';
import '../today/today_providers.dart';
import 'delivery_cards.dart';
import 'delivery_repository.dart';
import 'delivery_rules.dart';

/// Full-screen admin Delivery page (`OUT_FOR_DELIVERY` -> `DELIVERED` / `deliver-with-dues`):
/// 1. Customer 4-digit delivery code, or "Customer has no code" + required reason (hides code when Locked)
/// 2. Optional handover proof photos (`0–3`) via `/v1/admin/uploads/delivery-photos`
/// 3. Payment when money is due: Cash (`collectedCash: true`), UPI (`collectedUpi: {reference?}`), or Not paid yet (`POST /deliver-with-dues`)
/// 4. Pinned confirm button above the keyboard
class DeliveryScreen extends ConsumerStatefulWidget {
  const DeliveryScreen({
    super.key,
    required this.orderId,
    this.initialOrder,
    this.initialPaymentChoice,
  });

  final String orderId;
  final OrderDto? initialOrder;
  final DeliveryPaymentChoice? initialPaymentChoice;

  @override
  ConsumerState<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends ConsumerState<DeliveryScreen> {
  OrderDto? _order;
  ApiFailure? _loadFailure;
  bool _loading = false;

  PhotoUploadController? _photoController;
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _noCodeReasonController = TextEditingController();
  final TextEditingController _upiReferenceController = TextEditingController();
  final TextEditingController _duesReasonController = TextEditingController();

  bool _noCode = false;
  bool _lockedByError = false;
  DeliveryPaymentChoice? _paymentChoice;

  String? _upiReferenceError;
  String? _submitError;
  bool _submitting = false;

  ProviderSubscription<AsyncValue<RealtimeEvent>>? _realtimeSub;

  @override
  void initState() {
    super.initState();
    _paymentChoice = widget.initialPaymentChoice;
    _realtimeSub = ref.listenManual<AsyncValue<RealtimeEvent>>(
      realtimeEventsProvider,
      (_, next) {
        if (!next.hasValue) return;
        final event = next.requireValue;
        if (event is OrderUpdatedEvent && event.orderId == widget.orderId) {
          unawaited(_refreshOrderSilently());
        }
      },
    );

    if (widget.initialOrder != null) {
      _initializeFromOrder(widget.initialOrder!);
      unawaited(_refreshOrderSilently());
    } else {
      unawaited(_loadOrder());
    }
  }

  @override
  void dispose() {
    _realtimeSub?.close();
    _photoController?.dispose();
    _codeController.dispose();
    _noCodeReasonController.dispose();
    _upiReferenceController.dispose();
    _duesReasonController.dispose();
    super.dispose();
  }

  void _initializeFromOrder(OrderDto order) {
    _order = order;
    _photoController ??= PhotoUploadController(
      dio: ref.read(dioProvider),
      picker: ref.read(photoPickerProvider),
      kind: PhotoUploadKind.delivery,
      maxPhotos: maxDeliveryPhotos,
    );
  }

  Future<void> _loadOrder() async {
    setState(() {
      _loading = true;
      _loadFailure = null;
    });
    try {
      final order = await ref
          .read(deliveryRepositoryProvider)
          .fetchOrder(widget.orderId);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _initializeFromOrder(order);
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailure = ApiFailure.from(error);
      });
    }
  }

  Future<void> _refreshOrderSilently() async {
    try {
      final fresh = await ref
          .read(deliveryRepositoryProvider)
          .fetchOrder(widget.orderId);
      if (!mounted) return;
      setState(() {
        if (_order == null) {
          _initializeFromOrder(fresh);
        } else {
          _order = fresh;
        }
      });
    } on Object {
      // Preserve form state on transient background refresh failure.
    }
  }

  bool _isCodeLocked(OrderDto order) {
    return _lockedByError || order.deliveryCodeLocked == true;
  }

  Future<void> _submitDelivery() async {
    final order = _order;
    final photos = _photoController;
    if (order == null || photos == null || _submitting) return;

    final l10n = context.l10n;
    final hasAmountDue = order.amountDuePaise > 0;
    final locked = _isCodeLocked(order);
    final withoutCode = locked || _noCode;

    // Validate optional UPI reference before sending any request.
    if (hasAmountDue && _paymentChoice == DeliveryPaymentChoice.upi) {
      final rawRef = _upiReferenceController.text;
      if (!isValidUpiReference(rawRef)) {
        setState(() {
          _upiReferenceError = l10n.deliveryUpiReferenceInvalid;
          _submitError = l10n.deliveryUpiReferenceInvalid;
        });
        return;
      }
    }

    setState(() {
      _submitting = true;
      _submitError = null;
      _upiReferenceError = null;
    });

    final repo = ref.read(deliveryRepositoryProvider);
    final codeValue = withoutCode ? null : _codeController.text.trim();
    final noCodeReasonValue = withoutCode
        ? _noCodeReasonController.text.trim()
        : null;

    try {
      final OrderDto updated;
      final bool deliveredWithDues =
          hasAmountDue && _paymentChoice == DeliveryPaymentChoice.unpaid;

      if (deliveredWithDues) {
        updated = await repo.deliverWithDues(
          orderId: order.id,
          duesReason: _duesReasonController.text.trim(),
          code: codeValue,
          withoutCodeReason: noCodeReasonValue,
        );
      } else {
        final bool? collectedCash =
            hasAmountDue && _paymentChoice == DeliveryPaymentChoice.cash
            ? true
            : null;
        final String trimmedUpiRef = _upiReferenceController.text.trim();
        final CollectedUpiDto? collectedUpi =
            hasAmountDue && _paymentChoice == DeliveryPaymentChoice.upi
            ? CollectedUpiDto(
                reference: trimmedUpiRef.isEmpty ? null : trimmedUpiRef,
              )
            : null;

        updated = await repo.markDelivered(
          orderId: order.id,
          code: codeValue,
          noCodeReason: noCodeReasonValue,
          photoKeys: photos.uploadedKeys,
          collectedCash: collectedCash,
          collectedUpi: collectedUpi,
        );
      }

      if (!mounted) return;
      final snackText = deliveredWithDues
          ? l10n.deliverySuccessWithDuesSnack(
              updated.orderNumber,
              formatRupees(updated.amountDuePaise),
            )
          : l10n.deliverySuccessSnack(updated.orderNumber);
      final messenger = ScaffoldMessenger.maybeOf(context);

      ref.invalidate(todayBoardProvider);
      Navigator.of(context).pop(updated);
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(snackText)));
    } on Object catch (error) {
      if (!mounted) return;
      final failure = ApiFailure.from(error);
      final interpreted = interpretDeliveryFailure(failure, context.l10n);
      if (interpreted.wrongCode) {
        _codeController.clear();
      }
      setState(() {
        _submitting = false;
        if (interpreted.locked) {
          _lockedByError = true;
          _submitError = null;
        } else {
          _submitError = interpreted.message;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final order = _order;

    if (order == null) {
      return Scaffold(
        appBar: AppBar(titleSpacing: 0, title: Text(l10n.todayLegDelivery)),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ErrorState(
                body: (_loadFailure ?? ApiFailure(ApiFailureKind.server))
                    .userMessage(l10n),
                onRetry: () => unawaited(_loadOrder()),
              ),
      );
    }

    final photos = _photoController!;
    final locked = _isCodeLocked(order);
    final withoutCode = locked || _noCode;
    final hasAmountDue = order.amountDuePaise > 0;
    final isDeliverWithDues =
        hasAmountDue && _paymentChoice == DeliveryPaymentChoice.unpaid;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(l10n.deliveryScreenTitle(order.orderNumber)),
      ),
      body: ListenableBuilder(
        listenable: photos,
        builder: (context, _) {
          final block = evaluateDeliveryBlock(
            hasUploadingPhotos: photos.hasUploading,
            withoutCode: withoutCode,
            code: _codeController.text,
            noCodeReason: _noCodeReasonController.text,
            hasAmountDue: hasAmountDue,
            paymentChoice: _paymentChoice,
            duesReason: _duesReasonController.text,
          );

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    IdSpace.s4,
                    IdSpace.s3,
                    IdSpace.s4,
                    IdSpace.s6,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DeliveryCodeSectionCard(
                        isLocked: locked,
                        noCode: _noCode,
                        codeController: _codeController,
                        noCodeReasonController: _noCodeReasonController,
                        enabled: !_submitting,
                        onToggleNoCode: (next) {
                          setState(() {
                            _noCode = next;
                            if (next) {
                              _codeController.clear();
                            }
                            _submitError = null;
                          });
                        },
                        onInputChanged: () {
                          setState(() => _submitError = null);
                        },
                      ),
                      const SizedBox(height: IdSpace.s3),
                      PhotoStrip(
                        controller: photos,
                        title: l10n.deliveryPhotosTitle,
                        hint: l10n.deliveryPhotosHint,
                        extraHint:
                            isDeliverWithDues && photos.uploadedKeys.isNotEmpty
                            ? l10n.deliveryPhotosNotSavedWithDuesHint
                            : null,
                        enabled: !_submitting,
                      ),
                      const SizedBox(height: IdSpace.s3),
                      DeliveryPaymentSectionCard(
                        amountDuePaise: order.amountDuePaise,
                        choice: _paymentChoice,
                        upiReferenceController: _upiReferenceController,
                        upiReferenceError: _upiReferenceError,
                        duesReasonController: _duesReasonController,
                        enabled: !_submitting,
                        onSelectChoice: (next) {
                          setState(() {
                            _paymentChoice = next;
                            _upiReferenceError = null;
                            _submitError = null;
                          });
                        },
                        onInputChanged: () {
                          setState(() {
                            _upiReferenceError = null;
                            _submitError = null;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              _PinnedDeliveryConfirmBar(
                block: block,
                errorMessage: _submitError,
                submitting: _submitting,
                deliverWithDues: isDeliverWithDues,
                disabled: _submitting || block != null,
                onConfirm: () => unawaited(_submitDelivery()),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PinnedDeliveryConfirmBar extends StatelessWidget {
  const _PinnedDeliveryConfirmBar({
    required this.block,
    required this.errorMessage,
    required this.submitting,
    required this.deliverWithDues,
    required this.disabled,
    required this.onConfirm,
  });

  final DeliveryBlockReason? block;
  final String? errorMessage;
  final bool submitting;
  final bool deliverWithDues;
  final bool disabled;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            IdSpace.s4,
            IdSpace.s3,
            IdSpace.s4,
            IdSpace.s3,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (errorMessage != null) ...[
                Semantics(
                  liveRegion: true,
                  child: Container(
                    key: const ValueKey<String>('delivery-error-banner'),
                    padding: const EdgeInsets.all(IdSpace.s3),
                    decoration: BoxDecoration(
                      color: c.dangerSoft,
                      borderRadius: BorderRadius.circular(IdRadius.md),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: IdSize.iconMd,
                          color: c.danger,
                        ),
                        const SizedBox(width: IdSpace.s2),
                        Expanded(
                          child: Text(
                            errorMessage!,
                            style: t.caption.copyWith(
                              color: c.danger,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: IdSpace.s2),
              ],
              if (block != null) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(
                    deliveryBlockMessage(block!, l10n),
                    textAlign: TextAlign.center,
                    style: t.caption.copyWith(
                      color: c.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: IdSpace.s2),
              ],
              FilledButton(
                key: const ValueKey<String>('delivery-confirm-button'),
                onPressed: disabled ? null : onConfirm,
                child: submitting
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: c.onPrimary,
                        ),
                      )
                    : Text(
                        deliverWithDues
                            ? l10n.deliveryConfirmWithDuesButton
                            : l10n.deliveryConfirmButton,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
