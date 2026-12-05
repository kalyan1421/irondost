// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_address_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateAddressDto _$CreateAddressDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['houseNo', 'street', 'city', 'state', 'pincode'],
    disallowNullValues: const [
      'label',
      'houseNo',
      'street',
      'city',
      'state',
      'pincode',
      'isPrimary',
    ],
  );
  return CreateAddressDto(
    label: CreateAddressDto._presentValue(json, 'label') == null
        ? "Home"
        : CreateAddressDto._read_label(
            CreateAddressDto._presentValue(json, 'label') as Object,
          ),
    houseNo: json['houseNo'] as String,
    building: json['building'] as String?,
    street: json['street'] as String,
    area: json['area'] as String?,
    landmark: json['landmark'] as String?,
    city: json['city'] as String,
    state: json['state'] as String,
    pincode: json['pincode'] as String,
    latitude: json['latitude'] as num?,
    longitude: json['longitude'] as num?,
    isPrimary: CreateAddressDto._presentValue(json, 'isPrimary') == null
        ? false
        : CreateAddressDto._read_isPrimary(
            CreateAddressDto._presentValue(json, 'isPrimary') as Object,
          ),
    additionalProperties:
        CreateAddressDto._extras(json, 'additionalProperties') == null
        ? const {}
        : CreateAddressDto._readExtras(
            CreateAddressDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CreateAddressDtoToJson(CreateAddressDto instance) =>
    <String, dynamic>{
      'label': ?CreateAddressDto._write_label(instance.label),
      'houseNo': instance.houseNo,
      'building': ?instance.building,
      'street': instance.street,
      'area': ?instance.area,
      'landmark': ?instance.landmark,
      'city': instance.city,
      'state': instance.state,
      'pincode': instance.pincode,
      'latitude': ?instance.latitude,
      'longitude': ?instance.longitude,
      'isPrimary': ?CreateAddressDto._write_isPrimary(instance.isPrimary),
    };
