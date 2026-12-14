import 'package:flutter/foundation.dart';

import '../../data/api_client.dart';
import '../../l10n/l10n.dart';

const int maxPickupPhotos = 5;
const int maxIntakePieces = 1000;
const int maxIntakeNoteLength = 300;
const int maxLineQuantity = 500;

/// One editable basket line on the Pickup screen.
@immutable
class PickupDraftLine {
  const PickupDraftLine({
    required this.catalogItemId,
    required this.name,
    required this.unit,
    required this.unitPricePaise,
    required this.quantity,
  });

  final String catalogItemId;
  final String name;
  final ItemUnit unit;
  final num unitPricePaise;
  final int quantity;

  PickupDraftLine copyWith({int? quantity, num? unitPricePaise}) {
    return PickupDraftLine(
      catalogItemId: catalogItemId,
      name: name,
      unit: unit,
      unitPricePaise: unitPricePaise ?? this.unitPricePaise,
      quantity: quantity ?? this.quantity,
    );
  }

  OrderLineInput toInput() {
    return OrderLineInput(catalogItemId: catalogItemId, quantity: quantity);
  }
}

/// True when every booked line on [order] references a catalogue item and can be repriced.
bool canEditOrderItems(OrderDto order) {
  return order.items.isNotEmpty &&
      order.items.every(
        (item) =>
            item.catalogItemId != null && item.catalogItemId!.trim().isNotEmpty,
      );
}

List<PickupDraftLine> draftLinesFromOrder(OrderDto order) {
  return <PickupDraftLine>[
    for (final item in order.items)
      if (item.catalogItemId != null && item.catalogItemId!.trim().isNotEmpty)
        PickupDraftLine(
          catalogItemId: item.catalogItemId!,
          name: item.name,
          unit: item.unit,
          unitPricePaise: item.unitPricePaise,
          quantity: item.quantity.toInt(),
        ),
  ];
}

List<PickupDraftLine> draftLinesFromAdjustment(OrderAdjustmentDto adjustment) {
  return <PickupDraftLine>[
    for (final item in adjustment.itemsAfter)
      if (item.catalogItemId != null && item.catalogItemId!.trim().isNotEmpty)
        PickupDraftLine(
          catalogItemId: item.catalogItemId!,
          name: item.name,
          unit: item.unit,
          unitPricePaise: item.unitPricePaise,
          quantity: item.quantity.toInt(),
        ),
  ];
}

String draftLinesFingerprint(List<PickupDraftLine> lines) {
  return lines
      .map((line) => '${line.catalogItemId}:${line.quantity}')
      .join(',');
}

/// Booked piece count excluding weight-based (`KG`) lines, matching web admin `intake-card.tsx`.
int bookedPiecesCount(OrderDto order) {
  var total = 0;
  for (final item in order.items) {
    if (item.unit != ItemUnit.kg) {
      total += item.quantity.toInt();
    }
  }
  return total;
}

/// Returns the active `PENDING_CUSTOMER` price adjustment on [order], if any.
OrderAdjustmentDto? pendingPriceApproval(OrderDto order) {
  final adjustments = order.adjustments;
  if (adjustments == null) return null;
  for (final adj in adjustments) {
    if (adj.status == AdjustmentStatus.pendingCustomer) {
      return adj;
    }
  }
  return null;
}

/// Extracts saved `(key, url)` pairs from [intake], falling back to parsing `intake/<file>` from URLs.
List<({String? key, String url})> savedIntakePhotos(OrderIntakeDto? intake) {
  if (intake == null) return const <({String? key, String url})>[];
  final keys = intake.photoKeys;
  final result = <({String? key, String url})>[];
  for (var i = 0; i < intake.photoUrls.length; i++) {
    final url = intake.photoUrls[i];
    final explicitKey = (keys != null && i < keys.length) ? keys[i] : null;
    final key = (explicitKey != null && explicitKey.isNotEmpty)
        ? explicitKey
        : _intakeKeyFromUrl(url);
    result.add((key: key, url: url));
  }
  return result;
}

String? _intakeKeyFromUrl(String url) {
  final match = RegExp(r'(intake/[^/?#]+)(?:[?#].*)?$').firstMatch(url);
  return match?.group(1);
}

/// Why the "Picked up" confirm button is blocked, following partner `pickupBlock` (`photo`, `approval`, `draft`) + pieces.
enum PickupBlockReason {
  uploadingPhoto,
  photo,
  pieces,
  approval,
  checkingQuote,
  quoteError,
  sendApprovalFirst,
}

PickupBlockReason? evaluatePickupBlock({
  required bool hasUploadingPhotos,
  required int uploadedPhotoCount,
  required int piecesCount,
  required bool hasPendingApproval,
  required bool itemsDirty,
  required bool isQuoting,
  required bool hasQuoteError,
  required ItemEditPreviewDto? quote,
}) {
  if (hasUploadingPhotos) return PickupBlockReason.uploadingPhoto;
  if (uploadedPhotoCount < 1) return PickupBlockReason.photo;
  if (piecesCount < 1) return PickupBlockReason.pieces;
  if (hasPendingApproval) return PickupBlockReason.approval;
  if (itemsDirty) {
    if (isQuoting) return PickupBlockReason.checkingQuote;
    if (hasQuoteError || quote == null) return PickupBlockReason.quoteError;
    if (quote.requiresApproval) return PickupBlockReason.sendApprovalFirst;
  }
  return null;
}

String pickupBlockMessage(PickupBlockReason reason, AppLocalizations l10n) {
  return switch (reason) {
    PickupBlockReason.uploadingPhoto => l10n.pickupBlockedUploading,
    PickupBlockReason.photo => l10n.pickupBlockedNoPhoto,
    PickupBlockReason.pieces => l10n.pickupBlockedPiecesZero,
    PickupBlockReason.approval => l10n.pickupBlockedApproval,
    PickupBlockReason.checkingQuote => l10n.pickupBlockedCheckingQuote,
    PickupBlockReason.quoteError => l10n.pickupBlockedQuoteError,
    PickupBlockReason.sendApprovalFirst => l10n.pickupBlockedSendApprovalFirst,
  };
}
