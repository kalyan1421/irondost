// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_referral_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminReferralDto _$AdminReferralDtoFromJson(Map<String, dynamic> json) =>
    AdminReferralDto(
      id: json['id'] as String,
      code: json['code'] as String,
      status: ReferralStatus.fromJson(json['status'] as String),
      referrer: ReferralPersonDto.fromJson(
        json['referrer'] as Map<String, dynamic>,
      ),
      friend: ReferralPersonDto.fromJson(
        json['friend'] as Map<String, dynamic>,
      ),
      firstOrder: json['firstOrder'] == null
          ? null
          : ReferralOrderRefDto.fromJson(
              json['firstOrder'] as Map<String, dynamic>,
            ),
      rewardCode: json['rewardCode'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      rewardedAt: json['rewardedAt'] == null
          ? null
          : DateTime.parse(json['rewardedAt'] as String),
    );

Map<String, dynamic> _$AdminReferralDtoToJson(AdminReferralDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'code': instance.code,
      'status': instance.status,
      'referrer': instance.referrer,
      'friend': instance.friend,
      'firstOrder': ?instance.firstOrder,
      'rewardCode': ?instance.rewardCode,
      'createdAt': instance.createdAt.toIso8601String(),
      'rewardedAt': ?instance.rewardedAt?.toIso8601String(),
    };
