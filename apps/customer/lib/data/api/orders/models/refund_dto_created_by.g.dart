// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'refund_dto_created_by.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RefundDtoCreatedBy _$RefundDtoCreatedByFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'name'],
    disallowNullValues: const ['id'],
  );
  return RefundDtoCreatedBy(
    id: json['id'] as String,
    name: json['name'] as String?,
    additionalProperties:
        RefundDtoCreatedBy._extras(json, 'additionalProperties') == null
        ? const {}
        : RefundDtoCreatedBy._readExtras(
            RefundDtoCreatedBy._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RefundDtoCreatedByToJson(RefundDtoCreatedBy instance) =>
    <String, dynamic>{'id': instance.id, 'name': instance.name};
