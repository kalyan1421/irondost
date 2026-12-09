// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'not_serviceable_reason.dart';

part 'check_address_result_dto.g.dart';

@JsonSerializable()
class CheckAddressResultDto {
  const CheckAddressResultDto({
    required this.served,
    required this.reason,
    required this.distanceKm,
    required this.verified,
  });

  factory CheckAddressResultDto.fromJson(Map<String, Object?> json) =>
      _$CheckAddressResultDtoFromJson(json);

  /// Whether a pickup can be booked here under the saved settings
  final bool served;
  final NotServiceableReason? reason;

  /// Straight-line km from the centre; null without a centre or a map position
  final num? distanceKm;

  /// Whether the answer rests on a map position or a PIN code on the served list. False means "served" only because there was nothing to check: a phone order needs a map pin or a served PIN code.
  final bool verified;

  Map<String, Object?> toJson() => _$CheckAddressResultDtoToJson(this);
}
