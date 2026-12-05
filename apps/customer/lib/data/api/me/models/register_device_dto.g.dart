// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'register_device_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RegisterDeviceDto _$RegisterDeviceDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['fcmToken', 'platform', 'app'],
    disallowNullValues: const ['fcmToken', 'platform', 'app'],
  );
  return RegisterDeviceDto(
    fcmToken: json['fcmToken'] as String,
    platform: RegisterDeviceDto._read_platform(json['platform']),
    app: RegisterDeviceDto._read_app(json['app']),
    additionalProperties:
        RegisterDeviceDto._extras(json, 'additionalProperties') == null
        ? const {}
        : RegisterDeviceDto._readExtras(
            RegisterDeviceDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RegisterDeviceDtoToJson(RegisterDeviceDto instance) =>
    <String, dynamic>{
      'fcmToken': instance.fcmToken,
      'platform': ?RegisterDeviceDto._write_platform(instance.platform),
      'app': ?RegisterDeviceDto._write_app(instance.app),
    };
