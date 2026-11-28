// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'referral_reward_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReferralRewardDto _$ReferralRewardDtoFromJson(Map<String, dynamic> json) =>
    ReferralRewardDto(
      code: json['code'] as String,
      discountPaise: json['discountPaise'] as num,
      validTo: DateTime.parse(json['validTo'] as String),
      usedAt: json['usedAt'] == null
          ? null
          : DateTime.parse(json['usedAt'] as String),
    );

Map<String, dynamic> _$ReferralRewardDtoToJson(ReferralRewardDto instance) =>
    <String, dynamic>{
      'code': instance.code,
      'discountPaise': instance.discountPaise,
      'validTo': instance.validTo.toIso8601String(),
      'usedAt': instance.usedAt?.toIso8601String(),
    };
