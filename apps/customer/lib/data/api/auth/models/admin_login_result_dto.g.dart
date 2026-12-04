// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_login_result_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminLoginResultDto _$AdminLoginResultDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['token'],
    disallowNullValues: const ['token'],
  );
  return AdminLoginResultDto(
    token: json['token'] as String,
    additionalProperties:
        AdminLoginResultDto._extras(json, 'additionalProperties') == null
        ? const {}
        : AdminLoginResultDto._readExtras(
            AdminLoginResultDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdminLoginResultDtoToJson(
  AdminLoginResultDto instance,
) => <String, dynamic>{'token': instance.token};
