import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/error_state.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../order_detail/order_detail_providers.dart';
import '../photos/photo_picker.dart';
import '../photos/photo_strip.dart';
import '../photos/photo_upload_controller.dart';
import '../realtime/realtime.dart';
import '../today/today_providers.dart';
import 'pickup_items_card.dart';
import 'pickup_repository.dart';
import 'pickup_rules.dart';

/// Full-screen admin Pickup page (`PENDING` / `PICKUP_ASSIGNED` -> `PICKED_UP`):
/// 1. Photos (`1–5`) via `/v1/admin/uploads/intake-photos`
/// 2. Pieces counted (`>= 1`) + optional note
/// 3. Items editing + live `POST /items/quote` + price approval guard (`order.updated`)
/// 4. Pinned "Picked up" confirm button (`PUT /items` if changed -> `PUT /intake` -> `POST /status`)
class PickupScreen extends ConsumerStatefulWidget {
  const PickupScreen({super.key, required this.orderId, this.initialOrder});

  final String orderId;
  final OrderDto? initialOrder;

  @override
  ConsumerState<PickupScreen> createState() => _PickupScreenState();
}

class _PickupScreenState extends ConsumerState<PickupScreen> {
  OrderDto? _order;
  ApiFailure? _loadFailure;
  bool _loading = false;

  PhotoUploadController? _photoController;
  final TextEditingController _noteController = TextEditingController();
  int _piecesCount = 1;

  List<PickupDraftLine> _draftLines = <PickupDraftLine>[];
  String _baseFingerprint = '';
  num? _baseRevision;
  String? _watchedPendingId;
  PickupApprovalNotice? _approvalNotice;

  ItemEditPreviewDto? _quote;
  String? _quoteErrorMessage;
  bool _isQuoting = false;
  int _quoteGeneration = 0;

  bool _sendingApproval = false;
  bool _submitting = false;
  String? _submitError;

  ProviderSubscription<AsyncValue<RealtimeEvent>>? _realtimeSub;

  @override
  void initState() {
    super.initState();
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
    _noteController.dispose();
    super.dispose();
  }

  void _initializeFromOrder(OrderDto order) {
    _order = order;
    _piecesCount = order.intake?.count.toInt() ?? bookedPiecesCount(order);
    _noteController.text = order.intake?.note ?? '';
    final lines = draftLinesFromOrder(order);
    _draftLines = lines;
    _baseFingerprint = draftLinesFingerprint(lines);
    _baseRevision = order.revision;
    _watchedPendingId = pendingPriceApproval(order)?.id;
    _photoController ??= PhotoUploadController(
      dio: ref.read(dioProvider),
      picker: ref.read(photoPickerProvider),
      kind: PhotoUploadKind.intake,
      maxPhotos: maxPickupPhotos,
      initialSavedPhotos: savedIntakePhotos(order.intake),
    );
  }

  void _reconcileUpdatedOrder(OrderDto fresh) {
    final pending = pendingPriceApproval(fresh);
    final freshLines = draftLinesFromOrder(fresh);
    final freshFingerprint = draftLinesFingerprint(freshLines);

    PickupApprovalNotice? nextNotice = _approvalNotice;
    if (pending != null && pending.id != _watchedPendingId) {
      _watchedPendingId = pending.id;
      nextNotice = null;
    } else if (pending == null && _watchedPendingId != null) {
      OrderAdjustmentDto? decided;
      for (final adj in fresh.adjustments ?? const <OrderAdjustmentDto>[]) {
        if (adj.id == _watchedPendingId) {
          decided = adj;
          break;
        }
      }
      _watchedPendingId = null;
      nextNotice = decided?.status == AdjustmentStatus.approved
          ? PickupApprovalNotice.approved
          : PickupApprovalNotice.declined;
    }

    final orderItemsChanged =
        fresh.revision != _baseRevision || freshFingerprint != _baseFingerprint;

    setState(() {
      _order = fresh;
      _approvalNotice = nextNotice;
      if (orderItemsChanged || nextNotice != null) {
        _baseRevision = fresh.revision;
        _baseFingerprint = freshFingerprint;
        _draftLines = freshLines;
        _quote = null;
        _quoteErrorMessage = null;
        _isQuoting = false;
        _quoteGeneration++;
        if (nextNotice == PickupApprovalNotice.approved &&
            fresh.intake == null) {
          _piecesCount = bookedPiecesCount(fresh);
        }
      }
    });
  }

  Future<void> _loadOrder() async {
    setState(() {
      _loading = true;
      _loadFailure = null;
    });
    try {
      final order = await ref
          .read(pickupRepositoryProvider)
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
          .read(pickupRepositoryProvider)
          .fetchOrder(widget.orderId);
      if (!mounted) return;
      if (_order == null) {
        setState(() => _initializeFromOrder(fresh));
      } else {
        _reconcileUpdatedOrder(fresh);
      }
    } on Object {
      // Keep current pickup draft and photos intact on background refresh failure.
    }
  }

  bool _isItemsDirty(OrderDto order) {
    if (!canEditOrderItems(order)) return false;
    if (pendingPriceApproval(order) != null) return false;
    return draftLinesFingerprint(_draftLines) != _baseFingerprint;
  }

  void _onDraftChanged(List<PickupDraftLine> nextLines) {
    final order = _order;
    if (order == null) return;
    final nextFingerprint = draftLinesFingerprint(nextLines);
    final dirty = nextFingerprint != _baseFingerprint;
    final gen = ++_quoteGeneration;

    setState(() {
      _draftLines = nextLines;
      _approvalNotice = null;
      _submitError = null;
      _quoteErrorMessage = null;
      if (!dirty) {
        _quote = null;
        _isQuoting = false;
      } else {
        _isQuoting = true;
      }
    });

    if (dirty && nextLines.isNotEmpty) {
      unawaited(_runQuote(order: order, lines: nextLines, generation: gen));
    }
  }

  Future<void> _runQuote({
    required OrderDto order,
    required List<PickupDraftLine> lines,
    required int generation,
  }) async {
    try {
      final preview = await ref
          .read(pickupRepositoryProvider)
          .quoteItems(
            orderId: order.id,
            items: lines.map((line) => line.toInput()).toList(),
            expectedRevision: order.revision,
          );
      if (!mounted || generation != _quoteGeneration) return;
      setState(() {
        _quote = preview;
        _isQuoting = false;
        _quoteErrorMessage = null;
      });
    } on Object catch (error) {
      if (!mounted || generation != _quoteGeneration) return;
      setState(() {
        _quote = null;
        _isQuoting = false;
        _quoteErrorMessage = ApiFailure.from(error).userMessage(context.l10n);
      });
    }
  }

  void _changeItemQuantity(String catalogItemId, int delta) {
    final next = <PickupDraftLine>[
      for (final line in _draftLines)
        if (line.catalogItemId == catalogItemId)
          line.copyWith(
            quantity: (line.quantity + delta).clamp(1, maxLineQuantity),
          )
        else
          line,
    ];
    _onDraftChanged(next);
  }

  void _removeItem(String catalogItemId) {
    if (_draftLines.length <= 1) return;
    final next = _draftLines
        .where((line) => line.catalogItemId != catalogItemId)
        .toList();
    _onDraftChanged(next);
  }

  void _addCatalogItem(CatalogItemDto item) {
    final exists = _draftLines.any((line) => line.catalogItemId == item.id);
    final next = exists
        ? <PickupDraftLine>[
            for (final line in _draftLines)
              if (line.catalogItemId == item.id)
                line.copyWith(
                  quantity: (line.quantity + 1).clamp(1, maxLineQuantity),
                )
              else
                line,
          ]
        : <PickupDraftLine>[
            ..._draftLines,
            PickupDraftLine(
              catalogItemId: item.id,
              name: item.name,
              unit: item.unit,
              unitPricePaise: item.effectivePricePaise,
              quantity: 1,
            ),
          ];
    _onDraftChanged(next);
  }

  void _undoItemChanges() {
    final order = _order;
    if (order == null) return;
    _quoteGeneration++;
    setState(() {
      _draftLines = draftLinesFromOrder(order);
      _quote = null;
      _quoteErrorMessage = null;
      _isQuoting = false;
      _submitError = null;
    });
  }

  Future<void> _requestCustomerApproval() async {
    final order = _order;
    if (order == null || _sendingApproval || _submitting) return;

    setState(() {
      _sendingApproval = true;
      _submitError = null;
    });

    try {
      final updated = await ref
          .read(pickupRepositoryProvider)
          .updateItems(
            orderId: order.id,
            items: _draftLines.map((line) => line.toInput()).toList(),
            expectedRevision: order.revision,
          );
      if (!mounted) return;
      _reconcileUpdatedOrder(updated);
      ref.invalidate(orderDetailProvider(widget.orderId));
      ref.invalidate(todayBoardProvider);
    } on Object catch (error) {
      if (!mounted) return;
      final msg = ApiFailure.from(error).userMessage(context.l10n);
      setState(() {
        _submitError = context.l10n.pickupStepFailedItems(msg);
      });
    } finally {
      if (mounted) {
        setState(() => _sendingApproval = false);
      }
    }
  }

  Future<void> _confirmPickedUp() async {
    final order = _order;
    final photos = _photoController;
    if (order == null || photos == null || _submitting || _sendingApproval) {
      return;
    }

    final l10n = context.l10n;
    final repo = ref.read(pickupRepositoryProvider);

    setState(() {
      _submitting = true;
      _submitError = null;
    });

    var workingOrder = order;

    // Step 1: PUT /items (only when changed).
    if (_isItemsDirty(workingOrder)) {
      try {
        workingOrder = await repo.updateItems(
          orderId: workingOrder.id,
          items: _draftLines.map((line) => line.toInput()).toList(),
          expectedRevision: workingOrder.revision,
        );
        if (!mounted) return;
        _reconcileUpdatedOrder(workingOrder);
        // If the server created a price approval, block until the customer decides.
        if (pendingPriceApproval(workingOrder) != null) {
          setState(() => _submitting = false);
          ref.invalidate(orderDetailProvider(widget.orderId));
          ref.invalidate(todayBoardProvider);
          return;
        }
      } on Object catch (error) {
        if (!mounted) return;
        final msg = ApiFailure.from(error).userMessage(context.l10n);
        setState(() {
          _submitting = false;
          _submitError = context.l10n.pickupStepFailedItems(msg);
        });
        return;
      }
    }

    // Step 2: PUT /intake (pieces, optional note, uploaded photo keys).
    try {
      workingOrder = await repo.recordIntake(
        orderId: workingOrder.id,
        count: _piecesCount,
        photoKeys: photos.uploadedKeys,
        note: _noteController.text,
      );
    } on Object catch (error) {
      if (!mounted) return;
      final msg = ApiFailure.from(error).userMessage(context.l10n);
      setState(() {
        _submitting = false;
        _submitError = context.l10n.pickupStepFailedIntake(msg);
      });
      return;
    }

    // Step 3: POST /status (PICKED_UP).
    final OrderDto finalOrder;
    try {
      finalOrder = await repo.markPickedUp(workingOrder.id);
    } on Object catch (error) {
      if (!mounted) return;
      final msg = ApiFailure.from(error).userMessage(context.l10n);
      setState(() {
        _submitting = false;
        _order = workingOrder;
        _submitError = context.l10n.pickupStepFailedStatus(msg);
      });
      return;
    }

    if (!mounted) return;
    final snackText = l10n.pickupSuccessSnack(finalOrder.orderNumber);
    final messenger = ScaffoldMessenger.maybeOf(context);

    ref.invalidate(todayBoardProvider);
    Navigator.of(context).pop(finalOrder);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(snackText)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final order = _order;

    if (order == null) {
      return Scaffold(
        appBar: AppBar(titleSpacing: 0, title: Text(l10n.todayLegPickup)),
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
    final editable = canEditOrderItems(order);
    final pending = pendingPriceApproval(order);
    final itemsDirty = _isItemsDirty(order);
    final busy = _submitting || _sendingApproval;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(l10n.pickupScreenTitle(order.orderNumber)),
      ),
      body: ListenableBuilder(
        listenable: photos,
        builder: (context, _) {
          final block = evaluatePickupBlock(
            hasUploadingPhotos: photos.hasUploading,
            uploadedPhotoCount: photos.uploadedKeys.length,
            piecesCount: _piecesCount,
            hasPendingApproval: pending != null,
            itemsDirty: itemsDirty,
            isQuoting: _isQuoting,
            hasQuoteError: _quoteErrorMessage != null,
            quote: _quote,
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
                      PhotoStrip(
                        controller: photos,
                        title: l10n.pickupPhotosTitle,
                        hint: l10n.pickupPhotosHint,
                        enabled: !busy,
                      ),
                      const SizedBox(height: IdSpace.s3),
                      _PiecesAndNoteCard(
                        piecesCount: _piecesCount,
                        bookedPieces: bookedPiecesCount(order),
                        noteController: _noteController,
                        enabled: !busy,
                        onPiecesChanged: (next) {
                          setState(() {
                            _piecesCount = next.clamp(0, maxIntakePieces);
                            _submitError = null;
                          });
                        },
                      ),
                      const SizedBox(height: IdSpace.s3),
                      PickupItemsCard(
                        order: order,
                        lines: _draftLines,
                        editable: editable,
                        itemsDirty: itemsDirty,
                        pendingApproval: pending,
                        approvalNotice: _approvalNotice,
                        isQuoting: _isQuoting,
                        quote: _quote,
                        quoteErrorMessage: _quoteErrorMessage,
                        busy: busy,
                        onChangeQuantity: _changeItemQuantity,
                        onRemoveLine: _removeItem,
                        onAddCatalogItem: _addCatalogItem,
                        onRequestApproval: () =>
                            unawaited(_requestCustomerApproval()),
                        onUndoChanges: _undoItemChanges,
                        repository: ref.read(pickupRepositoryProvider),
                      ),
                    ],
                  ),
                ),
              ),
              _PinnedPickupConfirmBar(
                block: block,
                errorMessage: _submitError,
                submitting: _submitting,
                disabled: busy || block != null,
                onConfirm: () => unawaited(_confirmPickedUp()),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PiecesAndNoteCard extends StatelessWidget {
  const _PiecesAndNoteCard({
    required this.piecesCount,
    required this.bookedPieces,
    required this.noteController,
    required this.enabled,
    required this.onPiecesChanged,
  });

  final int piecesCount;
  final int bookedPieces;
  final TextEditingController noteController;
  final bool enabled;
  final ValueChanged<int> onPiecesChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    return IdCard(
      padding: const EdgeInsets.all(IdSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(l10n.pickupPiecesTitle, style: t.title),
          ),
          const SizedBox(height: IdSpace.s1),
          Text(
            l10n.pickupPiecesBookedHint('$bookedPieces'),
            style: t.caption.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: IdSpace.s3),
          Row(
            children: [
              IconButton.outlined(
                key: const ValueKey<String>('pickup-pieces-minus'),
                tooltip: l10n.pickupPiecesDecreaseTooltip,
                onPressed: enabled && piecesCount > 0
                    ? () => onPiecesChanged(piecesCount - 1)
                    : null,
                icon: const Icon(Icons.remove, size: IdSize.iconMd),
              ),
              Container(
                constraints: const BoxConstraints(minWidth: 72),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: IdSpace.s3),
                child: Text(
                  '$piecesCount',
                  key: const ValueKey<String>('pickup-pieces-value'),
                  style: t.headline,
                ),
              ),
              IconButton.outlined(
                key: const ValueKey<String>('pickup-pieces-plus'),
                tooltip: l10n.pickupPiecesIncreaseTooltip,
                onPressed: enabled && piecesCount < maxIntakePieces
                    ? () => onPiecesChanged(piecesCount + 1)
                    : null,
                icon: const Icon(Icons.add, size: IdSize.iconMd),
              ),
            ],
          ),
          if (piecesCount < 1) ...[
            const SizedBox(height: IdSpace.s2),
            Text(
              l10n.pickupBlockedPiecesZero,
              style: t.caption.copyWith(
                color: c.danger,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: IdSpace.s4),
          Text(l10n.pickupNoteLabel, style: t.labelSm),
          const SizedBox(height: IdSpace.s2),
          TextField(
            key: const ValueKey<String>('pickup-note-input'),
            controller: noteController,
            enabled: enabled,
            maxLines: 2,
            maxLength: maxIntakeNoteLength,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(hintText: l10n.pickupNoteHint),
          ),
        ],
      ),
    );
  }
}

class _PinnedPickupConfirmBar extends StatelessWidget {
  const _PinnedPickupConfirmBar({
    required this.block,
    required this.errorMessage,
    required this.submitting,
    required this.disabled,
    required this.onConfirm,
  });

  final PickupBlockReason? block;
  final String? errorMessage;
  final bool submitting;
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
                    key: const ValueKey<String>('pickup-error-banner'),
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
                    pickupBlockMessage(block!, l10n),
                    key: const ValueKey<String>('pickup-block-reason'),
                    textAlign: TextAlign.center,
                    style: t.caption.copyWith(
                      color: c.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: IdSpace.s2),
              ],
              FilledButton(
                key: const ValueKey<String>('pickup-confirm-button'),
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
                    : Text(l10n.pickupConfirmButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
