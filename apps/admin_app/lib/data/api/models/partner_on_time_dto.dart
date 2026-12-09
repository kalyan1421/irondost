// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'on_time_rate_dto.dart';

part 'partner_on_time_dto.g.dart';

@JsonSerializable()
class PartnerOnTimeDto {
  const PartnerOnTimeDto({
    required this.driverId,
    required this.name,
    required this.pickup,
    required this.delivery,
  });

  factory PartnerOnTimeDto.fromJson(Map<String, Object?> json) =>
      _$PartnerOnTimeDtoFromJson(json);

  final String driverId;
  final String? name;
  final OnTimeRateDto pickup;
  final OnTimeRateDto delivery;

  Map<String, Object?> toJson() => _$PartnerOnTimeDtoToJson(this);
}
