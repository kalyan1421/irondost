import '../../core/format.dart';
import '../../core/storefront_input.dart';
import '../../data/api/export.dart';
import '../../l10n/l10n.dart';

/// Dispatch and partner keys on `UpdateSettingsDto` that must NEVER be shown or sent by the mobile admin app.
const Set<String> forbiddenSettingsPatchKeys = <String>{
  'dispatchMode',
  'singlePartnerId',
  'dispatchLeadMinutes',
  'dispatchBatchSize',
  'offerTimeoutSeconds',
  'dispatchRetryMinutes',
  'driverMaxActiveLegs',
  'driverLocationMaxAgeMinutes',
  'cashSoftCapPaise',
};

/// Placeholder tokens supported by `orderEmailSubject` on the API.
const String orderEmailSubjectTokens =
    '{orderNumber} {total} {customerName} {area} {pickupSlot}';

const int maxOrderEmailRecipients = 10;
const int maxOrderEmailSubjectLength = 120;
const int maxWholeSetting = 10000;

final RegExp _pincodePattern = RegExp(r'^[1-9]\d{5}$');
final RegExp _supportPhonePattern = RegExp(r'^\+?\d{8,15}$');
final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
final RegExp _latitudePattern = RegExp(r'^-?\d{1,2}(?:\.\d+)?$');
final RegExp _longitudePattern = RegExp(r'^-?\d{1,3}(?:\.\d+)?$');
final RegExp _radiusKmPattern = RegExp(r'^\d{1,3}(?:\.\d)?$');
final RegExp _coordPairPattern = RegExp(
  r'^\s*(-?\d+(?:\.\d+)?)\s*[,;\s]\s*(-?\d+(?:\.\d+)?)\s*$',
);

/// Formats a numeric value without a trailing `.0` (`6.0` -> `'6'`, `2.4` -> `'2.4'`).
String formatCleanNumber(num value) {
  return value % 1 == 0 ? value.toInt().toString() : value.toString();
}

/// Parses comma/whitespace-separated 6-digit Indian PIN codes into a sorted unique list.
/// Returns `<String>[]` when [raw] is blank, or `null` when any entry is not a valid 6-digit PIN code.
List<String>? parseServicePincodes(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return <String>[];
  final tokens = trimmed
      .split(RegExp(r'[\s,]+'))
      .where((token) => token.isNotEmpty)
      .toList();
  if (tokens.any((token) => !_pincodePattern.hasMatch(token))) {
    return null;
  }
  final unique = tokens.toSet().toList()..sort();
  return unique;
}

/// Parses newline/comma/semicolon-separated order email recipients into a trimmed, lower-cased unique list.
List<String> parseOrderEmailRecipients(String raw) {
  final seen = <String>{};
  final result = <String>[];
  for (final part in raw.split(RegExp(r'[\n,;]+'))) {
    final normalized = part.trim().toLowerCase();
    if (normalized.isNotEmpty && seen.add(normalized)) {
      result.add(normalized);
    }
  }
  return result;
}

/// Basic RFC-compatible email check matching web admin's email validation.
bool isValidEmailAddress(String raw) {
  final trimmed = raw.trim();
  return trimmed.isNotEmpty && _emailPattern.hasMatch(trimmed);
}

/// Validates optional support phone numbers (`<= 20` chars, empty or `^\+?\d{8,15}$` ignoring spaces/hyphens).
bool isValidSupportPhone(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return true;
  if (trimmed.length > 20) return false;
  final compact = trimmed.replaceAll(RegExp(r'[\s-]'), '');
  return _supportPhonePattern.hasMatch(compact);
}

/// Splits a pasted `"17.4126, 78.4482"` Google Maps coordinate pair into latitude and longitude strings.
({String latitude, String longitude})? trySplitCoordinatePair(String raw) {
  final match = _coordPairPattern.firstMatch(raw);
  if (match == null) return null;
  return (latitude: match.group(1)!, longitude: match.group(2)!);
}

/// Editable draft state for all non-partner business settings on `/more/settings`.
class SettingsDraft {
  const SettingsDraft({
    required this.adjustmentExpiryHours,
    required this.issueFirstResponseHours,
    required this.minOrderPaise,
    required this.deliveryFeePaise,
    required this.freeDeliveryAbovePaise,
    required this.bookingCutoffMinutes,
    required this.maxAdvanceDays,
    required this.minTurnaroundHours,
    required this.pickupCapacityPerSlot,
    required this.expressEnabled,
    required this.expressTurnaroundHours,
    required this.expressSurchargePercent,
    required this.expressMinFeePaise,
    required this.serviceCenterLatitude,
    required this.serviceCenterLongitude,
    required this.serviceRadiusKm,
    required this.servicePincodes,
    required this.supportPhone,
    required this.supportEmail,
    required this.orderEmailEnabled,
    required this.orderEmailRecipients,
    required this.orderEmailSubject,
  });

  factory SettingsDraft.fromDto(BusinessSettingsDto s) {
    return SettingsDraft(
      adjustmentExpiryHours: s.adjustmentExpiryHours.toInt().toString(),
      issueFirstResponseHours: s.issueFirstResponseHours != null
          ? s.issueFirstResponseHours!.toInt().toString()
          : '',
      minOrderPaise: formatPaiseForInput(s.minOrderPaise),
      deliveryFeePaise: formatPaiseForInput(s.deliveryFeePaise),
      freeDeliveryAbovePaise: s.freeDeliveryAbovePaise != null
          ? formatPaiseForInput(s.freeDeliveryAbovePaise!)
          : '',
      bookingCutoffMinutes: s.bookingCutoffMinutes.toInt().toString(),
      maxAdvanceDays: s.maxAdvanceDays.toInt().toString(),
      minTurnaroundHours: s.minTurnaroundHours.toInt().toString(),
      pickupCapacityPerSlot: s.pickupCapacityPerSlot != null
          ? s.pickupCapacityPerSlot!.toInt().toString()
          : '',
      expressEnabled: s.expressEnabled,
      expressTurnaroundHours: s.expressTurnaroundHours.toInt().toString(),
      expressSurchargePercent: s.expressSurchargePercent.toInt().toString(),
      expressMinFeePaise: formatPaiseForInput(s.expressMinFeePaise),
      serviceCenterLatitude: s.serviceCenterLatitude != null
          ? formatCleanNumber(s.serviceCenterLatitude!)
          : '',
      serviceCenterLongitude: s.serviceCenterLongitude != null
          ? formatCleanNumber(s.serviceCenterLongitude!)
          : '',
      serviceRadiusKm: s.serviceRadiusKm != null
          ? formatCleanNumber(s.serviceRadiusKm!)
          : '',
      servicePincodes: s.servicePincodes.join(', '),
      supportPhone: s.supportPhone ?? '',
      supportEmail: s.supportEmail ?? '',
      orderEmailEnabled: s.orderEmailEnabled,
      orderEmailRecipients: s.orderEmailRecipients.join('\n'),
      orderEmailSubject: s.orderEmailSubject,
    );
  }

  final String adjustmentExpiryHours;
  final String issueFirstResponseHours;
  final String minOrderPaise;
  final String deliveryFeePaise;
  final String freeDeliveryAbovePaise;
  final String bookingCutoffMinutes;
  final String maxAdvanceDays;
  final String minTurnaroundHours;
  final String pickupCapacityPerSlot;
  final bool expressEnabled;
  final String expressTurnaroundHours;
  final String expressSurchargePercent;
  final String expressMinFeePaise;
  final String serviceCenterLatitude;
  final String serviceCenterLongitude;
  final String serviceRadiusKm;
  final String servicePincodes;
  final String supportPhone;
  final String supportEmail;
  final bool orderEmailEnabled;
  final String orderEmailRecipients;
  final String orderEmailSubject;
}

/// Validates [draft] and returns a map of field key -> user-facing validation error (empty when valid).
Map<String, String> validateSettingsDraft(
  SettingsDraft draft,
  AppLocalizations l10n,
) {
  final errors = <String, String>{};

  final adjHours = parseWholeNumber(draft.adjustmentExpiryHours);
  if (adjHours == null || adjHours < 1 || adjHours > 168) {
    errors['adjustmentExpiryHours'] = l10n.settingsErrorHours1To168;
  }

  if (draft.issueFirstResponseHours.trim().isNotEmpty) {
    final issueHours = parseWholeNumber(draft.issueFirstResponseHours);
    if (issueHours == null || issueHours < 1 || issueHours > 168) {
      errors['issueFirstResponseHours'] = l10n.settingsErrorOptionalHours1To168;
    }
  }

  if (parseRupeesToPaise(draft.minOrderPaise) == null) {
    errors['minOrderPaise'] = l10n.settingsErrorMoney;
  }
  if (parseRupeesToPaise(draft.deliveryFeePaise) == null) {
    errors['deliveryFeePaise'] = l10n.settingsErrorMoney;
  }
  if (draft.freeDeliveryAbovePaise.trim().isNotEmpty &&
      parseRupeesToPaise(draft.freeDeliveryAbovePaise) == null) {
    errors['freeDeliveryAbovePaise'] = l10n.settingsErrorMoney;
  }

  final cutoff = parseWholeNumber(draft.bookingCutoffMinutes);
  if (cutoff == null || cutoff < 0 || cutoff > maxWholeSetting) {
    errors['bookingCutoffMinutes'] = l10n.settingsErrorWholeMin0;
  }

  final maxDays = parseWholeNumber(draft.maxAdvanceDays);
  if (maxDays == null || maxDays < 1 || maxDays > maxWholeSetting) {
    errors['maxAdvanceDays'] = l10n.settingsErrorWholeMin1;
  }

  final minTurnaround = parseWholeNumber(draft.minTurnaroundHours);
  if (minTurnaround == null ||
      minTurnaround < 1 ||
      minTurnaround > maxWholeSetting) {
    errors['minTurnaroundHours'] = l10n.settingsErrorWholeMin1;
  }

  if (draft.pickupCapacityPerSlot.trim().isNotEmpty) {
    final cap = parseWholeNumber(draft.pickupCapacityPerSlot);
    if (cap == null || cap < 1 || cap > 1000) {
      errors['pickupCapacityPerSlot'] = l10n.settingsErrorCapacity;
    }
  }

  final expressHours = parseWholeNumber(draft.expressTurnaroundHours);
  if (expressHours == null || expressHours < 1 || expressHours > 168) {
    errors['expressTurnaroundHours'] = l10n.settingsErrorHours1To168;
  }

  final expressPct = parseWholeNumber(draft.expressSurchargePercent);
  if (expressPct == null || expressPct < 0 || expressPct > 300) {
    errors['expressSurchargePercent'] = l10n.settingsErrorPercent0To300;
  }

  if (parseRupeesToPaise(draft.expressMinFeePaise) == null) {
    errors['expressMinFeePaise'] = l10n.settingsErrorMoney;
  }

  final latTrim = draft.serviceCenterLatitude.trim();
  final lngTrim = draft.serviceCenterLongitude.trim();
  final radTrim = draft.serviceRadiusKm.trim();

  if (latTrim.isNotEmpty) {
    final lat = double.tryParse(latTrim);
    if (!_latitudePattern.hasMatch(latTrim) ||
        lat == null ||
        lat < -90 ||
        lat > 90) {
      errors['serviceCenterLatitude'] = l10n.settingsErrorLatitude;
    }
  }

  if (lngTrim.isNotEmpty) {
    final lng = double.tryParse(lngTrim);
    if (!_longitudePattern.hasMatch(lngTrim) ||
        lng == null ||
        lng < -180 ||
        lng > 180) {
      errors['serviceCenterLongitude'] = l10n.settingsErrorLongitude;
    }
  }

  if (radTrim.isNotEmpty) {
    final rad = double.tryParse(radTrim);
    if (!_radiusKmPattern.hasMatch(radTrim) ||
        rad == null ||
        rad < 0.5 ||
        rad > 100) {
      errors['serviceRadiusKm'] = l10n.settingsErrorRadius;
    }
  }

  final filledRadiusCount = <String>[
    latTrim,
    lngTrim,
    radTrim,
  ].where((v) => v.isNotEmpty).length;
  if (filledRadiusCount > 0 && filledRadiusCount < 3) {
    if (latTrim.isEmpty) {
      errors['serviceCenterLatitude'] = l10n.settingsErrorRadiusGroup;
    }
    if (lngTrim.isEmpty) {
      errors['serviceCenterLongitude'] = l10n.settingsErrorRadiusGroup;
    }
    if (radTrim.isEmpty) {
      errors['serviceRadiusKm'] = l10n.settingsErrorRadiusGroup;
    }
  }

  if (parseServicePincodes(draft.servicePincodes) == null) {
    errors['servicePincodes'] = l10n.settingsErrorPincodes;
  }

  if (!isValidSupportPhone(draft.supportPhone)) {
    errors['supportPhone'] = l10n.settingsErrorSupportPhone;
  }

  if (draft.supportEmail.trim().isNotEmpty &&
      !isValidEmailAddress(draft.supportEmail)) {
    errors['supportEmail'] = l10n.settingsErrorSupportEmail;
  }

  final recipients = parseOrderEmailRecipients(draft.orderEmailRecipients);
  if (recipients.length > maxOrderEmailRecipients) {
    errors['orderEmailRecipients'] = l10n.settingsErrorEmailTooMany;
  } else if (recipients.any((email) => !isValidEmailAddress(email))) {
    errors['orderEmailRecipients'] = l10n.settingsErrorEmailInvalid;
  } else if (draft.orderEmailEnabled && recipients.isEmpty) {
    errors['orderEmailRecipients'] = l10n.settingsErrorEmailRequired;
  }

  final subjectTrim = draft.orderEmailSubject.trim();
  if (subjectTrim.isEmpty || subjectTrim.length > maxOrderEmailSubjectLength) {
    errors['orderEmailSubject'] = l10n.settingsErrorEmailSubject;
  }

  return errors;
}

/// Human-readable summary of one changed setting shown in the strong confirmation dialog.
class SettingChangeEntry {
  const SettingChangeEntry({
    required this.key,
    required this.label,
    required this.before,
    required this.after,
  });

  final String key;
  final String label;
  final String before;
  final String after;
}

bool _sameNullableNum(num? a, num? b) {
  if (a == null && b == null) return true;
  if (a == null || b == null) return false;
  return a.toDouble() == b.toDouble();
}

bool _sameStringList(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Computes the exact diff-only PATCH map (preserving explicit `null` clears and excluding all dispatch/partner keys)
/// together with localized before/after rows for the strong confirmation dialog.
///
/// Assumes [draft] has passed [validateSettingsDraft].
({Map<String, Object?> patch, List<SettingChangeEntry> changes})
buildSettingsDiff({
  required SettingsDraft draft,
  required BusinessSettingsDto saved,
  required AppLocalizations l10n,
}) {
  final patch = <String, Object?>{};
  final changes = <SettingChangeEntry>[];

  void record({
    required String key,
    required Object? value,
    required String label,
    required String before,
    required String after,
  }) {
    patch[key] = value;
    changes.add(
      SettingChangeEntry(key: key, label: label, before: before, after: after),
    );
  }

  final adjHours = parseWholeNumber(draft.adjustmentExpiryHours);
  if (adjHours != null && adjHours != saved.adjustmentExpiryHours.toInt()) {
    record(
      key: 'adjustmentExpiryHours',
      value: adjHours,
      label: l10n.settingsAdjustmentExpiryLabel,
      before: '${saved.adjustmentExpiryHours.toInt()} h',
      after: '$adjHours h',
    );
  }

  final issueHours = draft.issueFirstResponseHours.trim().isEmpty
      ? null
      : parseWholeNumber(draft.issueFirstResponseHours);
  if (issueHours != saved.issueFirstResponseHours?.toInt()) {
    record(
      key: 'issueFirstResponseHours',
      value: issueHours,
      label: l10n.settingsIssueResponseLabel,
      before: saved.issueFirstResponseHours != null
          ? '${saved.issueFirstResponseHours!.toInt()} h'
          : l10n.settingsValueOff,
      after: issueHours != null ? '$issueHours h' : l10n.settingsValueOff,
    );
  }

  final minOrder = parseRupeesToPaise(draft.minOrderPaise);
  if (minOrder != null && minOrder != saved.minOrderPaise.round()) {
    record(
      key: 'minOrderPaise',
      value: minOrder,
      label: l10n.settingsMinOrderLabel,
      before: formatRupees(saved.minOrderPaise),
      after: formatRupees(minOrder),
    );
  }

  final deliveryFee = parseRupeesToPaise(draft.deliveryFeePaise);
  if (deliveryFee != null && deliveryFee != saved.deliveryFeePaise.round()) {
    record(
      key: 'deliveryFeePaise',
      value: deliveryFee,
      label: l10n.settingsDeliveryFeeLabel,
      before: formatRupees(saved.deliveryFeePaise),
      after: formatRupees(deliveryFee),
    );
  }

  final freeAbove = draft.freeDeliveryAbovePaise.trim().isEmpty
      ? null
      : parseRupeesToPaise(draft.freeDeliveryAbovePaise);
  if (freeAbove != saved.freeDeliveryAbovePaise?.round()) {
    record(
      key: 'freeDeliveryAbovePaise',
      value: freeAbove,
      label: l10n.settingsFreeDeliveryLabel,
      before: saved.freeDeliveryAbovePaise != null
          ? formatRupees(saved.freeDeliveryAbovePaise!)
          : l10n.settingsValueNeverFree,
      after: freeAbove != null
          ? formatRupees(freeAbove)
          : l10n.settingsValueNeverFree,
    );
  }

  final cutoff = parseWholeNumber(draft.bookingCutoffMinutes);
  if (cutoff != null && cutoff != saved.bookingCutoffMinutes.toInt()) {
    record(
      key: 'bookingCutoffMinutes',
      value: cutoff,
      label: l10n.settingsBookingCutoffLabel,
      before: '${saved.bookingCutoffMinutes.toInt()} min',
      after: '$cutoff min',
    );
  }

  final maxDays = parseWholeNumber(draft.maxAdvanceDays);
  if (maxDays != null && maxDays != saved.maxAdvanceDays.toInt()) {
    record(
      key: 'maxAdvanceDays',
      value: maxDays,
      label: l10n.settingsMaxAdvanceLabel,
      before: '${saved.maxAdvanceDays.toInt()} d',
      after: '$maxDays d',
    );
  }

  final minTurnaround = parseWholeNumber(draft.minTurnaroundHours);
  if (minTurnaround != null &&
      minTurnaround != saved.minTurnaroundHours.toInt()) {
    record(
      key: 'minTurnaroundHours',
      value: minTurnaround,
      label: l10n.settingsMinTurnaroundLabel,
      before: '${saved.minTurnaroundHours.toInt()} h',
      after: '$minTurnaround h',
    );
  }

  final capacity = draft.pickupCapacityPerSlot.trim().isEmpty
      ? null
      : parseWholeNumber(draft.pickupCapacityPerSlot);
  if (capacity != saved.pickupCapacityPerSlot?.toInt()) {
    record(
      key: 'pickupCapacityPerSlot',
      value: capacity,
      label: l10n.settingsPickupCapacityLabel,
      before: saved.pickupCapacityPerSlot != null
          ? saved.pickupCapacityPerSlot!.toInt().toString()
          : l10n.settingsValueNoLimit,
      after: capacity != null ? capacity.toString() : l10n.settingsValueNoLimit,
    );
  }

  if (draft.expressEnabled != saved.expressEnabled) {
    record(
      key: 'expressEnabled',
      value: draft.expressEnabled,
      label: l10n.settingsExpressEnabledTitle,
      before: saved.expressEnabled
          ? l10n.settingsValueOn
          : l10n.settingsValueOff,
      after: draft.expressEnabled
          ? l10n.settingsValueOn
          : l10n.settingsValueOff,
    );
  }

  final expressHours = parseWholeNumber(draft.expressTurnaroundHours);
  if (expressHours != null &&
      expressHours != saved.expressTurnaroundHours.toInt()) {
    record(
      key: 'expressTurnaroundHours',
      value: expressHours,
      label: l10n.settingsExpressTurnaroundLabel,
      before: '${saved.expressTurnaroundHours.toInt()} h',
      after: '$expressHours h',
    );
  }

  final expressPct = parseWholeNumber(draft.expressSurchargePercent);
  if (expressPct != null &&
      expressPct != saved.expressSurchargePercent.toInt()) {
    record(
      key: 'expressSurchargePercent',
      value: expressPct,
      label: l10n.settingsExpressSurchargeLabel,
      before: '${saved.expressSurchargePercent.toInt()}%',
      after: '$expressPct%',
    );
  }

  final expressMinFee = parseRupeesToPaise(draft.expressMinFeePaise);
  if (expressMinFee != null &&
      expressMinFee != saved.expressMinFeePaise.round()) {
    record(
      key: 'expressMinFeePaise',
      value: expressMinFee,
      label: l10n.settingsExpressMinFeeLabel,
      before: formatRupees(saved.expressMinFeePaise),
      after: formatRupees(expressMinFee),
    );
  }

  final nextLat = draft.serviceCenterLatitude.trim().isEmpty
      ? null
      : double.tryParse(draft.serviceCenterLatitude.trim());
  if (!_sameNullableNum(nextLat, saved.serviceCenterLatitude)) {
    record(
      key: 'serviceCenterLatitude',
      value: nextLat,
      label: l10n.settingsHubLatLabel,
      before: saved.serviceCenterLatitude != null
          ? formatCleanNumber(saved.serviceCenterLatitude!)
          : l10n.settingsValueNotSet,
      after: nextLat != null
          ? formatCleanNumber(nextLat)
          : l10n.settingsValueNotSet,
    );
  }

  final nextLng = draft.serviceCenterLongitude.trim().isEmpty
      ? null
      : double.tryParse(draft.serviceCenterLongitude.trim());
  if (!_sameNullableNum(nextLng, saved.serviceCenterLongitude)) {
    record(
      key: 'serviceCenterLongitude',
      value: nextLng,
      label: l10n.settingsHubLngLabel,
      before: saved.serviceCenterLongitude != null
          ? formatCleanNumber(saved.serviceCenterLongitude!)
          : l10n.settingsValueNotSet,
      after: nextLng != null
          ? formatCleanNumber(nextLng)
          : l10n.settingsValueNotSet,
    );
  }

  final nextRadius = draft.serviceRadiusKm.trim().isEmpty
      ? null
      : double.tryParse(draft.serviceRadiusKm.trim());
  if (!_sameNullableNum(nextRadius, saved.serviceRadiusKm)) {
    record(
      key: 'serviceRadiusKm',
      value: nextRadius,
      label: l10n.settingsRadiusKmLabel,
      before: saved.serviceRadiusKm != null
          ? '${formatCleanNumber(saved.serviceRadiusKm!)} km'
          : l10n.settingsValueNoLimit,
      after: nextRadius != null
          ? '${formatCleanNumber(nextRadius)} km'
          : l10n.settingsValueNoLimit,
    );
  }

  final nextPins = parseServicePincodes(draft.servicePincodes);
  final savedPins = List<String>.of(saved.servicePincodes)..sort();
  if (nextPins != null && !_sameStringList(nextPins, savedPins)) {
    record(
      key: 'servicePincodes',
      value: nextPins,
      label: l10n.settingsServicePincodesLabel,
      before: saved.servicePincodes.isEmpty
          ? l10n.settingsValueEveryPincode
          : saved.servicePincodes.join(', '),
      after: nextPins.isEmpty
          ? l10n.settingsValueEveryPincode
          : nextPins.join(', '),
    );
  }

  final nextPhone = draft.supportPhone.trim().isEmpty
      ? null
      : draft.supportPhone.trim();
  final savedPhone = (saved.supportPhone ?? '').trim().isEmpty
      ? null
      : saved.supportPhone!.trim();
  if (nextPhone != savedPhone) {
    record(
      key: 'supportPhone',
      value: nextPhone,
      label: l10n.settingsSupportPhoneLabel,
      before: savedPhone ?? l10n.settingsValueNotSet,
      after: nextPhone ?? l10n.settingsValueNotSet,
    );
  }

  final nextEmail = draft.supportEmail.trim().isEmpty
      ? null
      : draft.supportEmail.trim();
  final savedEmail = (saved.supportEmail ?? '').trim().isEmpty
      ? null
      : saved.supportEmail!.trim();
  if (nextEmail != savedEmail) {
    record(
      key: 'supportEmail',
      value: nextEmail,
      label: l10n.settingsSupportEmailLabel,
      before: savedEmail ?? l10n.settingsValueNotSet,
      after: nextEmail ?? l10n.settingsValueNotSet,
    );
  }

  if (draft.orderEmailEnabled != saved.orderEmailEnabled) {
    record(
      key: 'orderEmailEnabled',
      value: draft.orderEmailEnabled,
      label: l10n.settingsOrderEmailEnabledTitle,
      before: saved.orderEmailEnabled
          ? l10n.settingsValueOn
          : l10n.settingsValueOff,
      after: draft.orderEmailEnabled
          ? l10n.settingsValueOn
          : l10n.settingsValueOff,
    );
  }

  final nextRecipients = parseOrderEmailRecipients(draft.orderEmailRecipients);
  final savedRecipients = saved.orderEmailRecipients
      .map((e) => e.trim().toLowerCase())
      .where((e) => e.isNotEmpty)
      .toList();
  if (!_sameStringList(nextRecipients, savedRecipients)) {
    record(
      key: 'orderEmailRecipients',
      value: nextRecipients,
      label: l10n.settingsOrderEmailRecipientsLabel,
      before: savedRecipients.isEmpty
          ? l10n.settingsValueNotSet
          : savedRecipients.join(', '),
      after: nextRecipients.isEmpty
          ? l10n.settingsValueNotSet
          : nextRecipients.join(', '),
    );
  }

  final nextSubject = draft.orderEmailSubject.trim();
  if (nextSubject.isNotEmpty && nextSubject != saved.orderEmailSubject) {
    record(
      key: 'orderEmailSubject',
      value: nextSubject,
      label: l10n.settingsOrderEmailSubjectLabel,
      before: saved.orderEmailSubject,
      after: nextSubject,
    );
  }

  return (patch: patch, changes: changes);
}

enum AddressCheckVerdictTone { ok, bad, note }

class AddressCheckVerdict {
  const AddressCheckVerdict({
    required this.tone,
    required this.title,
    required this.detail,
  });

  final AddressCheckVerdictTone tone;
  final String title;
  final String detail;
}

/// Validates inputs for the "Check an address" card (`POST /v1/admin/settings/check-address`).
({CheckAddressDto? body, Map<String, String> errors}) validateCheckAddressInput({
  required String latitude,
  required String longitude,
  required String pincode,
  required AppLocalizations l10n,
}) {
  final errors = <String, String>{};
  final lat = latitude.trim();
  final lng = longitude.trim();
  final pin = pincode.trim();

  double? parsedLat;
  double? parsedLng;
  String? parsedPin;

  if (lat.isNotEmpty || lng.isNotEmpty) {
    final la = double.tryParse(lat);
    final lo = double.tryParse(lng);
    if (lat.isEmpty || la == null || !la.isFinite || la < -90 || la > 90) {
      errors['latitude'] = l10n.settingsErrorLatitude;
    }
    if (lng.isEmpty || lo == null || !lo.isFinite || lo < -180 || lo > 180) {
      errors['longitude'] = l10n.settingsErrorLongitude;
    }
    if (!errors.containsKey('latitude') && !errors.containsKey('longitude')) {
      parsedLat = la;
      parsedLng = lo;
    }
  }

  if (pin.isNotEmpty) {
    if (_pincodePattern.hasMatch(pin)) {
      parsedPin = pin;
    } else {
      errors['pincode'] = l10n.settingsCheckPinError;
    }
  }

  if (lat.isEmpty && lng.isEmpty && pin.isEmpty) {
    errors['form'] = l10n.settingsCheckFormError;
  }

  if (errors.isNotEmpty) {
    return (body: null, errors: errors);
  }

  return (
    body: CheckAddressDto(
      latitude: parsedLat,
      longitude: parsedLng,
      pincode: parsedPin,
    ),
    errors: const <String, String>{},
  );
}

/// One-line summary of the saved service area rules shown on the "Check an address" card.
String describeSavedServiceArea(
  BusinessSettingsDto settings,
  AppLocalizations l10n,
) {
  final radius = settings.serviceCenterLatitude != null &&
          settings.serviceRadiusKm != null
      ? l10n.settingsCheckRadiusWithin(
          formatCleanNumber(settings.serviceRadiusKm!),
        )
      : l10n.settingsCheckNoDistanceLimit;
  final pinCount = settings.servicePincodes.length;
  final pins = pinCount == 0
      ? l10n.settingsCheckEveryPin
      : (pinCount == 1
            ? l10n.settingsCheckPinsSingular('1')
            : l10n.settingsCheckPinsPlural(pinCount.toString()));
  return l10n.settingsCheckSavedSummary(radius, pins);
}

/// Formats the server's `CheckAddressResultDto` into a plain-language verdict matching web `check-address-card.tsx`.
AddressCheckVerdict describeAddressCheckResult({
  required CheckAddressResultDto result,
  required CheckAddressDto asked,
  required BusinessSettingsDto settings,
  required AppLocalizations l10n,
}) {
  final radius = settings.serviceRadiusKm != null
      ? formatCleanNumber(settings.serviceRadiusKm!)
      : null;
  final distance = result.distanceKm != null
      ? l10n.settingsCheckDistanceFromCentre(
          formatCleanNumber(result.distanceKm!),
        )
      : null;

  if (!result.served) {
    if (result.reason == NotServiceableReason.outsideRadius) {
      final detail = distance != null && radius != null
          ? l10n.settingsCheckPastLimit(distance, radius)
          : '${distance ?? l10n.settingsCheckVerdictOutsideRadiusTitle}.';
      return AddressCheckVerdict(
        tone: AddressCheckVerdictTone.bad,
        title: l10n.settingsCheckVerdictOutsideRadiusTitle,
        detail: detail,
      );
    }
    final askedPin = asked.pincode;
    final detail = askedPin != null && distance != null
        ? l10n.settingsCheckPinNotServedWithDistance(askedPin, distance)
        : (askedPin != null
              ? l10n.settingsCheckPinNotServedBody(askedPin)
              : l10n.newOrderAreaOutsidePincode);
    return AddressCheckVerdict(
      tone: AddressCheckVerdictTone.bad,
      title: l10n.settingsCheckVerdictOutsidePinTitle,
      detail: detail,
    );
  }

  if (!result.verified) {
    return AddressCheckVerdict(
      tone: AddressCheckVerdictTone.note,
      title: l10n.settingsCheckVerdictUnverifiedTitle,
      detail: l10n.settingsCheckVerdictUnverifiedBody,
    );
  }

  if (asked.latitude != null) {
    final detail = distance != null && radius != null
        ? l10n.settingsCheckInsideLimit(distance, radius)
        : '${distance ?? l10n.newOrderAreaInside}.';
    return AddressCheckVerdict(
      tone: AddressCheckVerdictTone.ok,
      title: l10n.settingsCheckVerdictServedTitle,
      detail: detail,
    );
  }

  return AddressCheckVerdict(
    tone: AddressCheckVerdictTone.ok,
    title: l10n.settingsCheckVerdictServedPinTitle,
    detail: radius != null
        ? l10n.settingsCheckVerdictServedPinAddCoords
        : l10n.settingsCheckVerdictServedPinBody,
  );
}
