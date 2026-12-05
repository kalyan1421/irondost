// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'referral_reward_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReferralRewardDto _$ReferralRewardDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['code', 'discountPaise', 'validTo', 'usedAt'],
    disallowNullValues: const ['code', 'discountPaise', 'validTo'],
  );
  return ReferralRewardDto(
    code: json['code'] as String,
    discountPaise: json['discountPaise'] as num,
    validTo: ReferralRewardDto._read_validTo(json['validTo']),
    usedAt: ReferralRewardDto._read_usedAt(json['usedAt']),
    additionalProperties:
        ReferralRewardDto._extras(json, 'additionalProperties') == null
        ? const {}
        : ReferralRewardDto._readExtras(
            ReferralRewardDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ReferralRewardDtoToJson(ReferralRewardDto instance) =>
    <String, dynamic>{
      'code': instance.code,
      'discountPaise': instance.discountPaise,
      'validTo': ?ReferralRewardDto._write_validTo(instance.validTo),
      'usedAt': ReferralRewardDto._write_usedAt(instance.usedAt),
    };
