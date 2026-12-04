// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_event_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrderEventDto _$OrderEventDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'fromStatus',
      'toStatus',
      'actorRole',
      'note',
      'createdAt',
    ],
    disallowNullValues: const [
      'fromStatus',
      'toStatus',
      'actorRole',
      'createdAt',
    ],
  );
  return OrderEventDto(
    fromStatus: OrderEventDto._read_fromStatus(json['fromStatus']),
    toStatus: OrderEventDto._read_toStatus(json['toStatus']),
    actorRole: OrderEventDto._read_actorRole(json['actorRole']),
    note: json['note'] as String?,
    createdAt: OrderEventDto._read_createdAt(json['createdAt']),
    additionalProperties:
        OrderEventDto._extras(json, 'additionalProperties') == null
        ? const {}
        : OrderEventDto._readExtras(
            OrderEventDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$OrderEventDtoToJson(OrderEventDto instance) =>
    <String, dynamic>{
      'fromStatus': ?OrderEventDto._write_fromStatus(instance.fromStatus),
      'toStatus': ?OrderEventDto._write_toStatus(instance.toStatus),
      'actorRole': ?OrderEventDto._write_actorRole(instance.actorRole),
      'note': instance.note,
      'createdAt': ?OrderEventDto._write_createdAt(instance.createdAt),
    };
