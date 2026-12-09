// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'distance_band.dart';

part 'area_interest_item_dto.g.dart';

@JsonSerializable()
class AreaInterestItemDto {
  const AreaInterestItemDto({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.pincode,
    required this.locality,
    required this.distanceKm,
    required this.band,
    required this.createdAt,
    required this.notifiedAt,
  });

  factory AreaInterestItemDto.fromJson(Map<String, Object?> json) =>
      _$AreaInterestItemDtoFromJson(json);

  final String id;
  final String customerId;
  final String? customerName;

  /// The number the customer signed in with (or typed at checkout)
  final String? customerPhone;
  final String pincode;
  final String locality;
  final num? distanceKm;
  final DistanceBand band;
  final DateTime createdAt;
  final DateTime? notifiedAt;

  Map<String, Object?> toJson() => _$AreaInterestItemDtoToJson(this);
}
