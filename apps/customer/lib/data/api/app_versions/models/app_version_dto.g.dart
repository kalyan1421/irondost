// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_version_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AppVersionDto _$AppVersionDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'app',
      'platform',
      'minVersion',
      'latestVersion',
      'storeUrl',
      'message',
    ],
    disallowNullValues: const [
      'app',
      'platform',
      'minVersion',
      'latestVersion',
    ],
  );
  return AppVersionDto(
    app: AppVersionDto._read_app(json['app']),
    platform: AppVersionDto._read_platform(json['platform']),
    minVersion: json['minVersion'] as String,
    latestVersion: json['latestVersion'] as String,
    storeUrl: json['storeUrl'] as String?,
    message: json['message'] as String?,
    additionalProperties:
        AppVersionDto._extras(json, 'additionalProperties') == null
        ? const {}
        : AppVersionDto._readExtras(
            AppVersionDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AppVersionDtoToJson(AppVersionDto instance) =>
    <String, dynamic>{
      'app': ?AppVersionDto._write_app(instance.app),
      'platform': ?AppVersionDto._write_platform(instance.platform),
      'minVersion': instance.minVersion,
      'latestVersion': instance.latestVersion,
      'storeUrl': instance.storeUrl,
      'message': instance.message,
    };
