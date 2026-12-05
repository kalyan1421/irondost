// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upsert_app_version_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UpsertAppVersionDto _$UpsertAppVersionDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['app', 'platform', 'minVersion', 'latestVersion'],
    disallowNullValues: const [
      'app',
      'platform',
      'minVersion',
      'latestVersion',
      'storeUrl',
      'message',
    ],
  );
  return UpsertAppVersionDto(
    app: UpsertAppVersionDto._read_app(json['app']),
    platform: UpsertAppVersionDto._read_platform(json['platform']),
    minVersion: json['minVersion'] as String,
    latestVersion: json['latestVersion'] as String,
    storeUrl: json['storeUrl'] as String?,
    message: json['message'] as String?,
    additionalProperties:
        UpsertAppVersionDto._extras(json, 'additionalProperties') == null
        ? const {}
        : UpsertAppVersionDto._readExtras(
            UpsertAppVersionDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$UpsertAppVersionDtoToJson(
  UpsertAppVersionDto instance,
) => <String, dynamic>{
  'app': ?UpsertAppVersionDto._write_app(instance.app),
  'platform': ?UpsertAppVersionDto._write_platform(instance.platform),
  'minVersion': instance.minVersion,
  'latestVersion': instance.latestVersion,
  'storeUrl': ?instance.storeUrl,
  'message': ?instance.message,
};
