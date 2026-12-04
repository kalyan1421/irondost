// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delivery_photo_dto_taken_by.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DeliveryPhotoDtoTakenBy _$DeliveryPhotoDtoTakenByFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'name'],
    disallowNullValues: const ['id'],
  );
  return DeliveryPhotoDtoTakenBy(
    id: json['id'] as String,
    name: json['name'] as String?,
    additionalProperties:
        DeliveryPhotoDtoTakenBy._extras(json, 'additionalProperties') == null
        ? const {}
        : DeliveryPhotoDtoTakenBy._readExtras(
            DeliveryPhotoDtoTakenBy._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$DeliveryPhotoDtoTakenByToJson(
  DeliveryPhotoDtoTakenBy instance,
) => <String, dynamic>{'id': instance.id, 'name': instance.name};
