// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'me_dto_driver.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MeDtoDriver _$MeDtoDriverFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'vehicleNumber',
      'licenseNumber',
      'isOnline',
      'latitude',
      'longitude',
      'locationUpdatedAt',
    ],
    disallowNullValues: const ['isOnline'],
  );
  return MeDtoDriver(
    vehicleNumber: json['vehicleNumber'] as String?,
    licenseNumber: json['licenseNumber'] as String?,
    isOnline: json['isOnline'] as bool,
    latitude: json['latitude'] as num?,
    longitude: json['longitude'] as num?,
    locationUpdatedAt: MeDtoDriver._read_locationUpdatedAt(
      json['locationUpdatedAt'],
    ),
    additionalProperties:
        MeDtoDriver._extras(json, 'additionalProperties') == null
        ? const {}
        : MeDtoDriver._readExtras(
            MeDtoDriver._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MeDtoDriverToJson(MeDtoDriver instance) =>
    <String, dynamic>{
      'vehicleNumber': instance.vehicleNumber,
      'licenseNumber': instance.licenseNumber,
      'isOnline': instance.isOnline,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'locationUpdatedAt': MeDtoDriver._write_locationUpdatedAt(
        instance.locationUpdatedAt,
      ),
    };
