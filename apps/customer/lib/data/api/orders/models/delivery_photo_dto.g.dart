// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delivery_photo_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DeliveryPhotoDto _$DeliveryPhotoDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['url', 'takenAt'],
    disallowNullValues: const ['url', 'takenAt'],
  );
  return DeliveryPhotoDto(
    url: json['url'] as String,
    takenAt: DeliveryPhotoDto._read_takenAt(json['takenAt']),
    takenBy: json['takenBy'] == null
        ? null
        : DeliveryPhotoDtoTakenBy.fromJson(
            json['takenBy'] as Map<String, dynamic>,
          ),
    additionalProperties:
        DeliveryPhotoDto._extras(json, 'additionalProperties') == null
        ? const {}
        : DeliveryPhotoDto._readExtras(
            DeliveryPhotoDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$DeliveryPhotoDtoToJson(DeliveryPhotoDto instance) =>
    <String, dynamic>{
      'url': instance.url,
      'takenAt': ?DeliveryPhotoDto._write_takenAt(instance.takenAt),
      'takenBy': ?instance.takenBy?.toJson(),
    };
