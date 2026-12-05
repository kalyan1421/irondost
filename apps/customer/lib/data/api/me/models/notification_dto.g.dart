// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

NotificationDto _$NotificationDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'type',
      'title',
      'body',
      'data',
      'readAt',
      'createdAt',
    ],
    disallowNullValues: const ['id', 'type', 'title', 'body', 'createdAt'],
  );
  return NotificationDto(
    id: json['id'] as String,
    type: json['type'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
    data: json['data'] == null
        ? null
        : NotificationDtoData.fromJson(json['data'] as Map<String, dynamic>),
    readAt: NotificationDto._read_readAt(json['readAt']),
    createdAt: NotificationDto._read_createdAt(json['createdAt']),
    additionalProperties:
        NotificationDto._extras(json, 'additionalProperties') == null
        ? const {}
        : NotificationDto._readExtras(
            NotificationDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$NotificationDtoToJson(NotificationDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'type': instance.type,
      'title': instance.title,
      'body': instance.body,
      'data': instance.data?.toJson(),
      'readAt': NotificationDto._write_readAt(instance.readAt),
      'createdAt': ?NotificationDto._write_createdAt(instance.createdAt),
    };
