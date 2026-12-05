// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'register_area_interest_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RegisterAreaInterestDto _$RegisterAreaInterestDtoFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['addressId'],
    disallowNullValues: const ['addressId'],
  );
  return RegisterAreaInterestDto(
    addressId: json['addressId'] as String,
    additionalProperties:
        RegisterAreaInterestDto._extras(json, 'additionalProperties') == null
        ? const {}
        : RegisterAreaInterestDto._readExtras(
            RegisterAreaInterestDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RegisterAreaInterestDtoToJson(
  RegisterAreaInterestDto instance,
) => <String, dynamic>{'addressId': instance.addressId};
