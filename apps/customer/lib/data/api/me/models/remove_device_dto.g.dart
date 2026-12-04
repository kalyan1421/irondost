// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'remove_device_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RemoveDeviceDto _$RemoveDeviceDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['fcmToken'],
    disallowNullValues: const ['fcmToken'],
  );
  return RemoveDeviceDto(
    fcmToken: json['fcmToken'] as String,
    additionalProperties:
        RemoveDeviceDto._extras(json, 'additionalProperties') == null
        ? const {}
        : RemoveDeviceDto._readExtras(
            RemoveDeviceDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RemoveDeviceDtoToJson(RemoveDeviceDto instance) =>
    <String, dynamic>{'fcmToken': instance.fcmToken};
