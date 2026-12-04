// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'start_session_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StartSessionDto _$StartSessionDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['app'],
    disallowNullValues: const ['app'],
  );
  return StartSessionDto(
    app: StartSessionDto._read_app(json['app']),
    additionalProperties:
        StartSessionDto._extras(json, 'additionalProperties') == null
        ? const {}
        : StartSessionDto._readExtras(
            StartSessionDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$StartSessionDtoToJson(StartSessionDto instance) =>
    <String, dynamic>{'app': ?StartSessionDto._write_app(instance.app)};
