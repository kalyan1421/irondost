// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'address_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AddressDto _$AddressDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'label',
      'houseNo',
      'building',
      'street',
      'area',
      'landmark',
      'city',
      'state',
      'pincode',
      'latitude',
      'longitude',
      'isPrimary',
      'formatted',
      'serviceable',
      'notServiceableReason',
    ],
    disallowNullValues: const [
      'id',
      'label',
      'houseNo',
      'street',
      'city',
      'state',
      'pincode',
      'isPrimary',
      'formatted',
      'serviceable',
      'notServiceableReason',
    ],
  );
  return AddressDto(
    id: json['id'] as String,
    label: json['label'] as String,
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
    isPrimary: json['isPrimary'] as bool,
    formatted: json['formatted'] as String,
    serviceable: json['serviceable'] as bool,
    notServiceableReason: AddressDto._read_notServiceableReason(
      json['notServiceableReason'],
    ),
    additionalProperties:
        AddressDto._extras(json, 'additionalProperties') == null
        ? const {}
        : AddressDto._readExtras(
            AddressDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AddressDtoToJson(AddressDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'label': instance.label,
      'houseNo': instance.houseNo,
      'building': instance.building,
      'street': instance.street,
      'area': instance.area,
      'landmark': instance.landmark,
      'city': instance.city,
      'state': instance.state,
      'pincode': instance.pincode,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'isPrimary': instance.isPrimary,
      'formatted': instance.formatted,
      'serviceable': instance.serviceable,
      'notServiceableReason': ?AddressDto._write_notServiceableReason(
        instance.notServiceableReason,
      ),
    };
