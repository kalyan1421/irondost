// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'referral_person_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReferralPersonDto _$ReferralPersonDtoFromJson(Map<String, dynamic> json) =>
    ReferralPersonDto(
      id: json['id'] as String,
      name: json['name'] as String?,
      phone: json['phone'] as String?,
    );

Map<String, dynamic> _$ReferralPersonDtoToJson(ReferralPersonDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': ?instance.name,
      'phone': ?instance.phone,
    };
