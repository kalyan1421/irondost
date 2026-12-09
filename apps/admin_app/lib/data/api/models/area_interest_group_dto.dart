// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'distance_band.dart';

part 'area_interest_group_dto.g.dart';

@JsonSerializable()
class AreaInterestGroupDto {
  const AreaInterestGroupDto({
    required this.pincode,
    required this.locality,
    required this.band,
    required this.count,
    required this.nearestKm,
    required this.newestAt,
  });

  factory AreaInterestGroupDto.fromJson(Map<String, Object?> json) =>
      _$AreaInterestGroupDtoFromJson(json);

  final String pincode;
  final String locality;
  final DistanceBand band;
  final num count;

  /// Nearest request to the centre, in km
  final num? nearestKm;
  final DateTime newestAt;

  Map<String, Object?> toJson() => _$AreaInterestGroupDtoToJson(this);
}
