import '../../data/api_client.dart';
import '../../l10n/l10n.dart';

const int maxDeliveryPhotos = 3;
const int deliveryReasonMinLength = 3;
const int deliveryReasonMaxLength = 300;
const int upiReferenceMaxLength = 40;

final RegExp _deliveryCodePattern = RegExp(r'^[0-9]{4}$');
final RegExp _upiReferencePattern = RegExp(r'^[A-Za-z0-9_-]{4,40}$');

/// Payment collection options when an order has a positive `amountDuePaise` at delivery.
enum DeliveryPaymentChoice { cash, upi, unpaid }

bool isValidDeliveryCode(String raw) => _deliveryCodePattern.hasMatch(raw.trim());

bool isValidDeliveryReason(String raw) {
  final len = raw.trim().length;
  return len >= deliveryReasonMinLength && len <= deliveryReasonMaxLength;
}

/// Empty is allowed (optional reference); non-empty must be 4–40 letters, digits, `-`, or `_`.
bool isValidUpiReference(String raw) {
  final trimmed = raw.trim();
  return trimmed.isEmpty || _upiReferencePattern.hasMatch(trimmed);
}

enum DeliveryBlockReason {
  uploadingPhoto,
  needCode,
  needNoCodeReason,
  needPaymentChoice,
  needDuesReason,
}

DeliveryBlockReason? evaluateDeliveryBlock({
  required bool hasUploadingPhotos,
  required bool withoutCode,
  required String code,
  required String noCodeReason,
  required bool hasAmountDue,
  required DeliveryPaymentChoice? paymentChoice,
  required String duesReason,
}) {
  if (hasUploadingPhotos) return DeliveryBlockReason.uploadingPhoto;
  if (withoutCode) {
    if (!isValidDeliveryReason(noCodeReason)) {
      return DeliveryBlockReason.needNoCodeReason;
    }
  } else {
    if (!isValidDeliveryCode(code)) {
      return DeliveryBlockReason.needCode;
    }
  }
  if (hasAmountDue) {
    if (paymentChoice == null) {
      return DeliveryBlockReason.needPaymentChoice;
    }
    if (paymentChoice == DeliveryPaymentChoice.unpaid &&
        !isValidDeliveryReason(duesReason)) {
      return DeliveryBlockReason.needDuesReason;
    }
  }
  return null;
}

String deliveryBlockMessage(
  DeliveryBlockReason reason,
  AppLocalizations l10n,
) {
  return switch (reason) {
    DeliveryBlockReason.uploadingPhoto => l10n.deliveryBlockedUploading,
    DeliveryBlockReason.needCode => l10n.deliveryBlockedNeedCode,
    DeliveryBlockReason.needNoCodeReason =>
      l10n.deliveryBlockedNeedNoCodeReason,
    DeliveryBlockReason.needPaymentChoice =>
      l10n.deliveryBlockedNeedPaymentChoice,
    DeliveryBlockReason.needDuesReason => l10n.deliveryBlockedNeedDuesReason,
  };
}

/// Maps API errors on delivery submission, surfacing remaining wrong-code tries and the 5-try Locked state.
({bool locked, bool wrongCode, String message}) interpretDeliveryFailure(
  ApiFailure failure,
  AppLocalizations l10n,
) {
  if (failure.code == 'DELIVERY_CODE_LOCKED' || failure.statusCode == 423) {
    return (
      locked: true,
      wrongCode: false,
      message: l10n.deliveryCodeLockedBody,
    );
  }
  if (failure.code == 'DELIVERY_CODE_WRONG') {
    final rawLeft = failure.details?['attemptsLeft'];
    final int? left = switch (rawLeft) {
      final num n => n.toInt(),
      final String s => int.tryParse(s),
      _ => null,
    };
    if (left != null && left <= 0) {
      return (
        locked: true,
        wrongCode: true,
        message: l10n.deliveryCodeLockedBody,
      );
    }
    // Staff wrong codes are not counted by the API, so show its message (check the code,
    // or deliver without it with a reason) rather than a tries counter.
    return (
      locked: false,
      wrongCode: true,
      message: failure.userMessage(l10n),
    );
  }
  return (locked: false, wrongCode: false, message: failure.userMessage(l10n));
}
