// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'dispatch_mode.dart';

part 'business_settings_dto.g.dart';

@JsonSerializable()
class BusinessSettingsDto {
  const BusinessSettingsDto({
    required this.adjustmentExpiryHours,
    required this.issueFirstResponseHours,
    required this.minOrderPaise,
    required this.deliveryFeePaise,
    required this.freeDeliveryAbovePaise,
    required this.minTurnaroundHours,
    required this.bookingCutoffMinutes,
    required this.maxAdvanceDays,
    required this.dispatchLeadMinutes,
    required this.dispatchBatchSize,
    required this.offerTimeoutSeconds,
    required this.dispatchRetryMinutes,
    required this.driverMaxActiveLegs,
    required this.driverLocationMaxAgeMinutes,
    required this.supportPhone,
    required this.supportEmail,
    required this.serviceCenterLatitude,
    required this.serviceCenterLongitude,
    required this.serviceRadiusKm,
    required this.servicePincodes,
    required this.pickupCapacityPerSlot,
    required this.expressEnabled,
    required this.expressTurnaroundHours,
    required this.expressSurchargePercent,
    required this.expressMinFeePaise,
    required this.cashSoftCapPaise,
    required this.dispatchMode,
    required this.singlePartnerId,
    required this.orderEmailEnabled,
    required this.orderEmailRecipients,
    required this.orderEmailSubject,
    required this.orderEmailConfigured,
    required this.updatedAt,
  });

  factory BusinessSettingsDto.fromJson(Map<String, Object?> json) =>
      _$BusinessSettingsDtoFromJson(json);

  final num adjustmentExpiryHours;
  final num? issueFirstResponseHours;
  final num minOrderPaise;

  /// The flat travel charge for a small order, in paise.
  final num deliveryFeePaise;

  /// Travel is free from this items total (before any coupon), in paise. Null = never free.
  final num? freeDeliveryAbovePaise;
  final num minTurnaroundHours;
  final num bookingCutoffMinutes;
  final num maxAdvanceDays;
  final num dispatchLeadMinutes;
  final num dispatchBatchSize;
  final num offerTimeoutSeconds;
  final num dispatchRetryMinutes;
  final num driverMaxActiveLegs;
  final num driverLocationMaxAgeMinutes;
  final String? supportPhone;
  final String? supportEmail;
  final num? serviceCenterLatitude;
  final num? serviceCenterLongitude;
  final num? serviceRadiusKm;
  final List<String> servicePincodes;

  /// Pickups one window can hold; null means no limit.
  final num? pickupCapacityPerSlot;
  final bool expressEnabled;
  final num expressTurnaroundHours;
  final num expressSurchargePercent;

  /// The smallest Express charge, in paise.
  final num expressMinFeePaise;

  /// Cash a partner may hold before being asked to hand it over, in paise. 0 = off.
  final num cashSoftCapPaise;
  final DispatchMode dispatchMode;
  final String? singlePartnerId;
  final bool orderEmailEnabled;
  final List<String> orderEmailRecipients;
  final String orderEmailSubject;

  /// The server has the Resend key and sender. Order emails are not sent without them, whatever the settings say.
  final bool orderEmailConfigured;
  final DateTime updatedAt;

  Map<String, Object?> toJson() => _$BusinessSettingsDtoToJson(this);
}
