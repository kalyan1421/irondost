// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'referral_status.dart';

part 'referred_by_dto.g.dart';

@JsonSerializable()
class ReferredByDto {
  const ReferredByDto({
    required this.referralId,
    required this.referrerId,
    required this.referrerName,
    required this.referrerPhone,
    required this.code,
    required this.status,
  });

  factory ReferredByDto.fromJson(Map<String, Object?> json) =>
      _$ReferredByDtoFromJson(json);

  final String referralId;
  final String referrerId;
  final String? referrerName;
  final String? referrerPhone;
  final String code;
  final ReferralStatus status;

  Map<String, Object?> toJson() => _$ReferredByDtoToJson(this);
}
