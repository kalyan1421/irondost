import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../core/format.dart';
import '../../data/api/export.dart';
import '../../l10n/l10n.dart';

const int overrideReasonMinLength = 5;
const int duesOverrideReasonMinLength = 3;
const int overrideReasonMaxLength = 300;
const int orderNotesMaxLength = 500;

enum NewOrderStep {
  customer,
  address,
  items,
  slots,
  review;

  String label(AppLocalizations l10n) {
    return switch (this) {
      NewOrderStep.customer => l10n.newOrderStepCustomer,
      NewOrderStep.address => l10n.newOrderStepAddress,
      NewOrderStep.items => l10n.newOrderStepItems,
      NewOrderStep.slots => l10n.newOrderStepSlots,
      NewOrderStep.review => l10n.newOrderStepReview,
    };
  }
}

@immutable
class SelectedOrderCustomer {
  const SelectedOrderCustomer({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.isActive,
  });

  factory SelectedOrderCustomer.fromListItem(CustomerListItemDto item) {
    return SelectedOrderCustomer(
      id: item.id,
      name: item.name,
      phone: item.phone,
      email: item.email,
      isActive: item.isActive,
    );
  }

  factory SelectedOrderCustomer.fromUser(UserDto user) {
    return SelectedOrderCustomer(
      id: user.id,
      name: user.name,
      phone: user.phone,
      email: user.email,
      isActive: user.isActive,
    );
  }

  final String id;
  final String? name;
  final String? phone;
  final String? email;
  final bool isActive;
}

@immutable
class ScheduleSlotOption {
  const ScheduleSlotOption({
    required this.date,
    required this.slot,
    required this.label,
    required this.available,
    this.reason,
  });

  factory ScheduleSlotOption.fromJson(Map<String, Object?> json) {
    return ScheduleSlotOption(
      date: (json['date'] as String?) ?? '',
      slot: TimeSlot.fromJson((json['slot'] as String?) ?? ''),
      label: (json['label'] as String?) ?? '',
      available: json['available'] == true,
      reason: json['reason'] as String?,
    );
  }

  factory ScheduleSlotOption.fromDto(SlotOptionDto dto) {
    return ScheduleSlotOption(
      date: dto.date,
      slot: dto.slot,
      label: dto.label,
      available: dto.available,
      reason: dto.reason?.json,
    );
  }

  final String date;
  final TimeSlot slot;
  final String label;
  final bool available;
  final String? reason;

  bool get isFull => !available && reason == 'FULL';

  String get key => '$date-${slot.toJson()}';

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is ScheduleSlotOption &&
            other.date == date &&
            other.slot == slot);
  }

  @override
  int get hashCode => Object.hash(date, slot);
}

enum AreaCheckState { checking, inside, needsLocation, outside, unknown }

AreaCheckState evaluateAreaCheck(
  CheckAddressResultDto? result, {
  required bool checking,
}) {
  if (checking) return AreaCheckState.checking;
  if (result == null) return AreaCheckState.unknown;
  if (!result.served) return AreaCheckState.outside;
  if (!result.verified) return AreaCheckState.needsLocation;
  return AreaCheckState.inside;
}

final RegExp _pincodePattern = RegExp(r'^\d{6}$');
final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
const String _idempotencyAlphabet =
    'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-';

bool isValidCustomerName(String raw) {
  final len = raw.trim().length;
  return len >= 2 && len <= 120;
}

bool isValidOptionalEmail(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return true;
  return trimmed.length <= 160 && _emailPattern.hasMatch(trimmed);
}

bool isValidPincode(String raw) => _pincodePattern.hasMatch(raw.trim());

({bool valid, double? lat, double? lng}) parseOptionalCoords(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return (valid: true, lat: null, lng: null);
  }
  final parts = trimmed.split(',');
  if (parts.length != 2) {
    return (valid: false, lat: null, lng: null);
  }
  final lat = double.tryParse(parts[0].trim());
  final lng = double.tryParse(parts[1].trim());
  if (lat == null ||
      lng == null ||
      !lat.isFinite ||
      !lng.isFinite ||
      lat < -90 ||
      lat > 90 ||
      lng < -180 ||
      lng > 180) {
    return (valid: false, lat: null, lng: null);
  }
  return (valid: true, lat: lat, lng: lng);
}

bool isValidFiveCharOverrideReason(String raw) {
  final len = raw.trim().length;
  return len >= overrideReasonMinLength && len <= overrideReasonMaxLength;
}

bool isValidDuesOverrideReason(String raw) {
  final len = raw.trim().length;
  return len >= duesOverrideReasonMinLength && len <= overrideReasonMaxLength;
}

String generateOrderIdempotencyKey([Random? random]) {
  final rng = random ?? Random();
  final buf = StringBuffer('ph_');
  for (var i = 0; i < 29; i++) {
    buf.write(_idempotencyAlphabet[rng.nextInt(_idempotencyAlphabet.length)]);
  }
  return buf.toString();
}

String? promoErrorMessage(QuoteDto quote, AppLocalizations l10n) {
  final err = quote.promoError;
  if (err == null) return null;
  return switch (err) {
    QuoteDtoPromoError.promoNotFound => l10n.newOrderPromoNotFound,
    QuoteDtoPromoError.promoExpired => l10n.newOrderPromoExpired,
    QuoteDtoPromoError.promoLimitReached => l10n.newOrderPromoLimitReached,
    QuoteDtoPromoError.promoMinOrder => l10n.newOrderPromoMinOrder(
      formatRupees(quote.promoShortfallPaise ?? 0),
    ),
    QuoteDtoPromoError.$unknown => l10n.newOrderPromoNotFound,
  };
}

String unitShortLabel(ItemUnit unit) {
  return switch (unit) {
    ItemUnit.piece => 'pc',
    ItemUnit.pair => 'pair',
    ItemUnit.valueSet => 'set',
    ItemUnit.kg => 'kg',
    ItemUnit.$unknown => 'pc',
  };
}
