// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'my_referral_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MyReferralDto _$MyReferralDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'code',
      'shareUrl',
      'shareText',
      'friendDiscountPaise',
      'friendMinOrderPaise',
      'rewardPaise',
      'joined',
      'rewarded',
      'rewards',
    ],
    disallowNullValues: const [
      'code',
      'shareUrl',
      'shareText',
      'friendDiscountPaise',
      'friendMinOrderPaise',
      'rewardPaise',
      'joined',
      'rewarded',
      'rewards',
    ],
  );
  return MyReferralDto(
    code: json['code'] as String,
    shareUrl: json['shareUrl'] as String,
    shareText: json['shareText'] as String,
    friendDiscountPaise: json['friendDiscountPaise'] as num,
    friendMinOrderPaise: json['friendMinOrderPaise'] as num,
    rewardPaise: json['rewardPaise'] as num,
    joined: json['joined'] as num,
    rewarded: json['rewarded'] as num,
    rewards: (json['rewards'] as List<dynamic>)
        .map((e) => ReferralRewardDto.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        MyReferralDto._extras(json, 'additionalProperties') == null
        ? const {}
        : MyReferralDto._readExtras(
            MyReferralDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MyReferralDtoToJson(MyReferralDto instance) =>
    <String, dynamic>{
      'code': instance.code,
      'shareUrl': instance.shareUrl,
      'shareText': instance.shareText,
      'friendDiscountPaise': instance.friendDiscountPaise,
      'friendMinOrderPaise': instance.friendMinOrderPaise,
      'rewardPaise': instance.rewardPaise,
      'joined': instance.joined,
      'rewarded': instance.rewarded,
      'rewards': instance.rewards.map((e) => e.toJson()).toList(),
    };
