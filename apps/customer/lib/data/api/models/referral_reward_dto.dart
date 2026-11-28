// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'referral_reward_dto.g.dart';

@JsonSerializable()
class ReferralRewardDto {
  const ReferralRewardDto({
    required this.code,
    required this.discountPaise,
    required this.validTo,
    required this.usedAt,
  });
  
  factory ReferralRewardDto.fromJson(Map<String, Object?> json) => _$ReferralRewardDtoFromJson(json);
  
  final String code;
  final num discountPaise;
  final DateTime validTo;

  /// When an order used it; null while it is still available.
  final DateTime? usedAt;

  Map<String, Object?> toJson() => _$ReferralRewardDtoToJson(this);
}
