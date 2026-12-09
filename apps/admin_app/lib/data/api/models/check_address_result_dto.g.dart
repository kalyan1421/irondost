// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'check_address_result_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CheckAddressResultDto _$CheckAddressResultDtoFromJson(
  Map<String, dynamic> json,
) => CheckAddressResultDto(
  served: json['served'] as bool,
  reason: json['reason'] == null
      ? null
      : NotServiceableReason.fromJson(json['reason'] as String),
  distanceKm: json['distanceKm'] as num?,
  verified: json['verified'] as bool,
);

Map<String, dynamic> _$CheckAddressResultDtoToJson(
  CheckAddressResultDto instance,
) => <String, dynamic>{
  'served': instance.served,
  'reason': ?instance.reason,
  'distanceKm': ?instance.distanceKm,
  'verified': instance.verified,
};
