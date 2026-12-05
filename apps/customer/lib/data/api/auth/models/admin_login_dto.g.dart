// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_login_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminLoginDto _$AdminLoginDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['email', 'password'],
    disallowNullValues: const ['email', 'password'],
  );
  return AdminLoginDto(
    email: json['email'] as String,
    password: json['password'] as String,
    additionalProperties:
        AdminLoginDto._extras(json, 'additionalProperties') == null
        ? const {}
        : AdminLoginDto._readExtras(
            AdminLoginDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdminLoginDtoToJson(AdminLoginDto instance) =>
    <String, dynamic>{'email': instance.email, 'password': instance.password};
