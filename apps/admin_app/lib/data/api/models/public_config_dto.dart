// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'slot_definition_dto.dart';

part 'public_config_dto.g.dart';

@JsonSerializable()
class PublicConfigDto {
  const PublicConfigDto({
    required this.appName,
    required this.supportPhone,
    required this.supportEmail,
    required this.minOrderPaise,
    required this.deliveryFeePaise,
    required this.freeDeliveryAbovePaise,
    required this.minTurnaroundHours,
    required this.maxAdvanceDays,
    required this.expressEnabled,
    required this.expressTurnaroundHours,
    required this.expressSurchargePercent,
    required this.expressMinFeePaise,
    required this.slots,
  });

  factory PublicConfigDto.fromJson(Map<String, Object?> json) =>
      _$PublicConfigDtoFromJson(json);

  final String appName;
  final String? supportPhone;
  final String? supportEmail;
  final num minOrderPaise;

  /// The flat travel charge for a small order, in paise.
  final num deliveryFeePaise;

  /// Travel is free from this items total (before any coupon), in paise. Null = never free.
  final num? freeDeliveryAbovePaise;
  final num minTurnaroundHours;
  final num maxAdvanceDays;
  final bool expressEnabled;

  /// Hours from pickup to the earliest delivery of an Express order.
  final num expressTurnaroundHours;

  /// The Express charge: this percent of the items subtotal (before any coupon) ...
  final num expressSurchargePercent;

  /// ... and at least this many paise.
  final num expressMinFeePaise;
  final List<SlotDefinitionDto> slots;

  Map<String, Object?> toJson() => _$PublicConfigDtoToJson(this);
}
