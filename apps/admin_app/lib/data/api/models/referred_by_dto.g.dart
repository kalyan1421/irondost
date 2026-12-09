// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'referred_by_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReferredByDto _$ReferredByDtoFromJson(Map<String, dynamic> json) =>
    ReferredByDto(
      referralId: json['referralId'] as String,
      referrerId: json['referrerId'] as String,
      referrerName: json['referrerName'] as String?,
      referrerPhone: json['referrerPhone'] as String?,
      code: json['code'] as String,
      status: ReferralStatus.fromJson(json['status'] as String),
    );

Map<String, dynamic> _$ReferredByDtoToJson(ReferredByDto instance) =>
    <String, dynamic>{
      'referralId': instance.referralId,
      'referrerId': instance.referrerId,
      'referrerName': ?instance.referrerName,
      'referrerPhone': ?instance.referrerPhone,
      'code': instance.code,
      'status': instance.status,
    };
