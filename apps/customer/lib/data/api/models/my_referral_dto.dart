// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'referral_reward_dto.dart';

part 'my_referral_dto.g.dart';

@JsonSerializable()
class MyReferralDto {
  const MyReferralDto({
    required this.code,
    required this.shareUrl,
    required this.shareText,
    required this.friendDiscountPaise,
    required this.friendMinOrderPaise,
    required this.rewardPaise,
    required this.joined,
    required this.rewarded,
    required this.rewards,
  });
  
  factory MyReferralDto.fromJson(Map<String, Object?> json) => _$MyReferralDtoFromJson(json);
  
  final String code;
  final String shareUrl;

  /// Ready-made message for the share sheet (includes the link).
  final String shareText;

  /// What the friend gets off their first order, in paise.
  final num friendDiscountPaise;

  /// The friend's first order must be at least this much (items total), in paise.
  final num friendMinOrderPaise;

  /// What the customer earns per friend, in paise.
  final num rewardPaise;

  /// Friends who placed a first order with the code (not voided).
  final num joined;

  /// Friends whose first order was delivered, so a reward code was issued.
  final num rewarded;

  /// Reward codes issued to the customer, newest first.
  final List<ReferralRewardDto> rewards;

  Map<String, Object?> toJson() => _$MyReferralDtoToJson(this);
}
