// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_intake_dto_unused_recorded_by.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrderIntakeDtoUnusedRecordedBy _$OrderIntakeDtoUnusedRecordedByFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'name'],
    disallowNullValues: const ['id'],
  );
  return OrderIntakeDtoUnusedRecordedBy(
    id: json['id'] as String,
    name: json['name'] as String?,
    additionalProperties:
        OrderIntakeDtoUnusedRecordedBy._extras(json, 'additionalProperties') ==
            null
        ? const {}
        : OrderIntakeDtoUnusedRecordedBy._readExtras(
            OrderIntakeDtoUnusedRecordedBy._extras(
              json,
              'additionalProperties',
            ),
          ),
  );
}

Map<String, dynamic> _$OrderIntakeDtoUnusedRecordedByToJson(
  OrderIntakeDtoUnusedRecordedBy instance,
) => <String, dynamic>{'id': instance.id, 'name': instance.name};
