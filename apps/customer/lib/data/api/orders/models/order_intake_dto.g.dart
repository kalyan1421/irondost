// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_intake_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrderIntakeDto _$OrderIntakeDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['count', 'note', 'photoUrls', 'recordedAt'],
    disallowNullValues: const ['count', 'photoUrls', 'photoKeys', 'recordedAt'],
  );
  return OrderIntakeDto(
    count: json['count'] as num,
    note: json['note'] as String?,
    photoUrls: (json['photoUrls'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    photoKeys: (json['photoKeys'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    recordedAt: OrderIntakeDto._read_recordedAt(json['recordedAt']),
    recordedBy: json['recordedBy'] == null
        ? null
        : OrderIntakeDtoUnusedRecordedBy.fromJson(
            json['recordedBy'] as Map<String, dynamic>,
          ),
    additionalProperties:
        OrderIntakeDto._extras(json, 'additionalProperties') == null
        ? const {}
        : OrderIntakeDto._readExtras(
            OrderIntakeDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$OrderIntakeDtoToJson(OrderIntakeDto instance) =>
    <String, dynamic>{
      'count': instance.count,
      'note': instance.note,
      'photoUrls': instance.photoUrls,
      'photoKeys': ?instance.photoKeys,
      'recordedAt': ?OrderIntakeDto._write_recordedAt(instance.recordedAt),
      'recordedBy': ?instance.recordedBy?.toJson(),
    };
