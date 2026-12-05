// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'me_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MeDto _$MeDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'phone',
      'phoneVerified',
      'name',
      'email',
      'role',
      'isActive',
      'isProfileComplete',
      'offersPush',
      'createdAt',
    ],
    disallowNullValues: const [
      'id',
      'phoneVerified',
      'role',
      'isActive',
      'isProfileComplete',
      'offersPush',
      'isTest',
      'createdAt',
    ],
  );
  return MeDto(
    id: json['id'] as String,
    phone: json['phone'] as String?,
    phoneVerified: json['phoneVerified'] as bool,
    name: json['name'] as String?,
    email: json['email'] as String?,
    role: MeDto._read_role(json['role']),
    isActive: json['isActive'] as bool,
    isProfileComplete: json['isProfileComplete'] as bool,
    offersPush: json['offersPush'] as bool,
    isTest: json['isTest'] as bool?,
    createdAt: MeDto._read_createdAt(json['createdAt']),
    driver: json['driver'] == null
        ? null
        : MeDtoDriver.fromJson(json['driver'] as Map<String, dynamic>),
    additionalProperties: MeDto._extras(json, 'additionalProperties') == null
        ? const {}
        : MeDto._readExtras(MeDto._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$MeDtoToJson(MeDto instance) => <String, dynamic>{
  'id': instance.id,
  'phone': instance.phone,
  'phoneVerified': instance.phoneVerified,
  'name': instance.name,
  'email': instance.email,
  'role': ?MeDto._write_role(instance.role),
  'isActive': instance.isActive,
  'isProfileComplete': instance.isProfileComplete,
  'offersPush': instance.offersPush,
  'isTest': ?instance.isTest,
  'createdAt': ?MeDto._write_createdAt(instance.createdAt),
  'driver': ?instance.driver?.toJson(),
};
