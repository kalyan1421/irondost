// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'service_area_check_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ServiceAreaCheckDto _$ServiceAreaCheckDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['serviceable', 'reason', 'distanceKm'],
    disallowNullValues: const ['serviceable', 'reason'],
  );
  return ServiceAreaCheckDto(
    serviceable: json['serviceable'] as bool,
    reason: ServiceAreaCheckDto._read_reason(json['reason']),
    distanceKm: json['distanceKm'] as num?,
    additionalProperties:
        ServiceAreaCheckDto._extras(json, 'additionalProperties') == null
        ? const {}
        : ServiceAreaCheckDto._readExtras(
            ServiceAreaCheckDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ServiceAreaCheckDtoToJson(
  ServiceAreaCheckDto instance,
) => <String, dynamic>{
  'serviceable': instance.serviceable,
  'reason': ?ServiceAreaCheckDto._write_reason(instance.reason),
  'distanceKm': instance.distanceKm,
};
