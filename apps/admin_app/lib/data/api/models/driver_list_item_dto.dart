// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'driver_list_item_dto.g.dart';

@JsonSerializable()
class DriverListItemDto {
  const DriverListItemDto({
    required this.id,
    required this.phone,
    required this.name,
    required this.isActive,
    required this.isOnline,
    required this.vehicleNumber,
    required this.licenseNumber,
    required this.latitude,
    required this.longitude,
    required this.locationUpdatedAt,
    required this.lastLoginAt,
    required this.activeLegs,
    required this.cashHeldPaise,
    required this.overCap,
  });

  factory DriverListItemDto.fromJson(Map<String, Object?> json) =>
      _$DriverListItemDtoFromJson(json);

  final String id;
  final String phone;
  final String? name;
  final bool isActive;
  final bool isOnline;
  final String? vehicleNumber;
  final String? licenseNumber;
  final num? latitude;
  final num? longitude;
  final DateTime? locationUpdatedAt;
  final DateTime? lastLoginAt;
  final num activeLegs;

  /// Cash the partner collected and has not handed over yet, in paise.
  final num cashHeldPaise;

  /// cashHeldPaise is above the soft cap (Settings). Always false when the cap is 0 (off).
  final bool overCap;

  Map<String, Object?> toJson() => _$DriverListItemDtoToJson(this);
}
