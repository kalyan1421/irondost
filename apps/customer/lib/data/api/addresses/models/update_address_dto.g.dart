// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_address_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UpdateAddressDto _$UpdateAddressDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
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
  return UpdateAddressDto(
    label: UpdateAddressDto._presentValue(json, 'label') == null
        ? "Home"
        : UpdateAddressDto._read_label(
            UpdateAddressDto._presentValue(json, 'label') as Object,
          ),
    houseNo: json['houseNo'] as String?,
    building: json['building'] as String?,
    street: json['street'] as String?,
    area: json['area'] as String?,
    landmark: json['landmark'] as String?,
    city: json['city'] as String?,
    state: json['state'] as String?,
    pincode: json['pincode'] as String?,
    latitude: json['latitude'] as num?,
    longitude: json['longitude'] as num?,
    isPrimary: UpdateAddressDto._presentValue(json, 'isPrimary') == null
        ? false
        : UpdateAddressDto._read_isPrimary(
            UpdateAddressDto._presentValue(json, 'isPrimary') as Object,
          ),
    additionalProperties:
        UpdateAddressDto._extras(json, 'additionalProperties') == null
        ? const {}
        : UpdateAddressDto._readExtras(
            UpdateAddressDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$UpdateAddressDtoToJson(UpdateAddressDto instance) =>
    <String, dynamic>{
      'label': ?UpdateAddressDto._write_label(instance.label),
      'houseNo': ?instance.houseNo,
      'building': ?instance.building,
      'street': ?instance.street,
      'area': ?instance.area,
      'landmark': ?instance.landmark,
      'city': ?instance.city,
      'state': ?instance.state,
      'pincode': ?instance.pincode,
      'latitude': ?instance.latitude,
      'longitude': ?instance.longitude,
      'isPrimary': ?UpdateAddressDto._write_isPrimary(instance.isPrimary),
    };
