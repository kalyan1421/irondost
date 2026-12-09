// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'distance_band.dart';

part 'area_interest_band_total_dto.g.dart';

@JsonSerializable()
class AreaInterestBandTotalDto {
  const AreaInterestBandTotalDto({
    required this.band,
    required this.count,
  });
  
  factory AreaInterestBandTotalDto.fromJson(Map<String, Object?> json) => _$AreaInterestBandTotalDtoFromJson(json);
  
  final DistanceBand band;
  final num count;

  Map<String, Object?> toJson() => _$AreaInterestBandTotalDtoToJson(this);
}
