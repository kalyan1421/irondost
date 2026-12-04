// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UserDto _$UserDtoFromJson(Map<String, dynamic> json) {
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
  return UserDto(
    id: json['id'] as String,
    phone: json['phone'] as String?,
    phoneVerified: json['phoneVerified'] as bool,
    name: json['name'] as String?,
    email: json['email'] as String?,
    role: UserDto._read_role(json['role']),
    isActive: json['isActive'] as bool,
    isProfileComplete: json['isProfileComplete'] as bool,
    offersPush: json['offersPush'] as bool,
    isTest: json['isTest'] as bool?,
    createdAt: UserDto._read_createdAt(json['createdAt']),
    additionalProperties: UserDto._extras(json, 'additionalProperties') == null
        ? const {}
        : UserDto._readExtras(UserDto._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$UserDtoToJson(UserDto instance) => <String, dynamic>{
  'id': instance.id,
  'phone': instance.phone,
  'phoneVerified': instance.phoneVerified,
  'name': instance.name,
  'email': instance.email,
  'role': ?UserDto._write_role(instance.role),
  'isActive': instance.isActive,
  'isProfileComplete': instance.isProfileComplete,
  'offersPush': instance.offersPush,
  'isTest': ?instance.isTest,
  'createdAt': ?UserDto._write_createdAt(instance.createdAt),
};
