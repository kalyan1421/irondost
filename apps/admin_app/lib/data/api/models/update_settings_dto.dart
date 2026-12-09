// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'dispatch_mode.dart';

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
    this.dispatchLeadMinutes,
    this.dispatchBatchSize,
    this.offerTimeoutSeconds,
    this.dispatchRetryMinutes,
    this.driverMaxActiveLegs,
    this.driverLocationMaxAgeMinutes,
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
    this.cashSoftCapPaise,
    this.dispatchMode,
    this.singlePartnerId,
    this.orderEmailEnabled,
    this.orderEmailRecipients,
    this.orderEmailSubject,
  });

  factory UpdateSettingsDto.fromJson(Map<String, Object?> json) =>
      _$UpdateSettingsDtoFromJson(json);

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
  final num? dispatchLeadMinutes;
  final num? dispatchBatchSize;
  final num? offerTimeoutSeconds;
  final num? dispatchRetryMinutes;
  final num? driverMaxActiveLegs;
  final num? driverLocationMaxAgeMinutes;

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

  /// A partner holding more cash than this (in paise) is asked to hand it over at the shop. 0 turns it off. Default 500000 (₹5,000).
  final num? cashSoftCapPaise;

  /// OFFERS: online partners get offers and accept. MANUAL: staff assign every pickup and delivery. SINGLE_PARTNER: every pickup (when placed) and delivery (when ready) goes straight to singlePartnerId. Staff can assign by hand in every mode.
  final DispatchMode? dispatchMode;

  /// The partner for SINGLE_PARTNER mode: an active delivery partner (400 NOT_A_PARTNER otherwise). Null clears it.
  final String? singlePartnerId;

  /// Email the team for every new order (needs the Resend key and sender on the server).
  final bool? orderEmailEnabled;

  /// Who gets the new-order email: up to 10 addresses. Saved trimmed, lower-cased and without duplicates.
  final List<String>? orderEmailRecipients;

  /// Subject of the new-order email. Placeholders: {orderNumber} {total} {customerName} {area} {pickupSlot}.
  final String? orderEmailSubject;

  Map<String, Object?> toJson() => _$UpdateSettingsDtoToJson(this);
}
