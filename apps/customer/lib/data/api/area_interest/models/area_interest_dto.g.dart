// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'area_interest_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AreaInterestDto _$AreaInterestDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'pincode', 'locality', 'createdAt'],
    disallowNullValues: const ['id', 'pincode', 'locality', 'createdAt'],
  );
  return AreaInterestDto(
    id: json['id'] as String,
    pincode: json['pincode'] as String,
    locality: json['locality'] as String,
    createdAt: AreaInterestDto._read_createdAt(json['createdAt']),
    additionalProperties:
        AreaInterestDto._extras(json, 'additionalProperties') == null
        ? const {}
        : AreaInterestDto._readExtras(
            AreaInterestDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AreaInterestDtoToJson(AreaInterestDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'pincode': instance.pincode,
      'locality': instance.locality,
      'createdAt': ?AreaInterestDto._write_createdAt(instance.createdAt),
    };
