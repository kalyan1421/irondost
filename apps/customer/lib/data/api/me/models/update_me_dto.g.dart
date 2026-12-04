// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_me_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UpdateMeDto _$UpdateMeDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['name']);
  return UpdateMeDto(
    name: json['name'] as String?,
    email: json['email'] as String?,
    phone: json['phone'] as String?,
    additionalProperties:
        UpdateMeDto._extras(json, 'additionalProperties') == null
        ? const {}
        : UpdateMeDto._readExtras(
            UpdateMeDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$UpdateMeDtoToJson(UpdateMeDto instance) =>
    <String, dynamic>{
      'name': ?instance.name,
      'email': ?instance.email,
      'phone': ?instance.phone,
    };
