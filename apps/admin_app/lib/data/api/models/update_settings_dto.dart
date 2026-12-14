// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'update_settings_dto.g.dart';

@JsonSerializable()
class UpdateSettingsDto {
  const UpdateSettingsDto({
    this.adjustmentExpiryHours,
    this.issueFirstResponseHours,
    this.minOrderPaise,
    this.deliveryFeePaise,
    this.freeDeliveryAbovePaise,
    this.minTurnaroundHours,
    this.bookingCutoffMinutes,
    this.maxAdvanceDays,
    this.supportPhone,
    this.supportEmail,
    this.serviceCenterLatitude,
    this.serviceCenterLongitude,
    this.serviceRadiusKm,
    this.servicePincodes,
    this.pickupCapacityPerSlot,
    this.expressEnabled,
    this.expressTurnaroundHours,
    this.expressSurchargePercent,
    this.expressMinFeePaise,
    this.orderEmailEnabled,
    this.orderEmailRecipients,
    this.orderEmailSubject,
  });
  
  factory UpdateSettingsDto.fromJson(Map<String, Object?> json) => _$UpdateSettingsDtoFromJson(json);
  
  /// Price-approval expiry, in hours.
  final num? adjustmentExpiryHours;

  /// Public first-response target; null keeps the promise off.
  final num? issueFirstResponseHours;
  final num? minOrderPaise;

  /// The flat travel charge for a small order, in paise (0 = no charge).
  final num? deliveryFeePaise;

  /// Travel is free when the items total, before any coupon, reaches this many paise. Null = the charge always applies.
  final num? freeDeliveryAbovePaise;
  final num? minTurnaroundHours;
  final num? bookingCutoffMinutes;
  final num? maxAdvanceDays;

  /// Send null to clear
  final String? supportPhone;

  /// Send null to clear
  final String? supportEmail;

  /// Hub latitude. Set with longitude and radius, or clear all three with null.
  final num? serviceCenterLatitude;
  final num? serviceCenterLongitude;

  /// Kilometres from the hub; null serves any distance
  final num? serviceRadiusKm;

  /// Served 6-digit PIN codes; empty serves every PIN code
  final List<String>? servicePincodes;

  /// Pickups one window (a pickup date and slot) can hold. Null means no limit.
  final num? pickupCapacityPerSlot;

  /// Offer Express (next-day) orders. Keep off until the app version with Express is in the stores.
  final bool? expressEnabled;

  /// Hours from pickup to the earliest delivery of an Express order.
  final num? expressTurnaroundHours;

  /// The Express charge, as a percent of the items subtotal before any coupon.
  final num? expressSurchargePercent;

  /// The smallest Express charge, in paise.
  final num? expressMinFeePaise;

  /// Email the team for every new order (needs the Resend key and sender on the server).
  final bool? orderEmailEnabled;

  /// Who gets the new-order email: up to 10 addresses. Saved trimmed, lower-cased and without duplicates.
  final List<String>? orderEmailRecipients;

  /// Subject of the new-order email. Placeholders: {orderNumber} {total} {customerName} {area} {pickupSlot}.
  final String? orderEmailSubject;

  Map<String, Object?> toJson() => _$UpdateSettingsDtoToJson(this);
}
