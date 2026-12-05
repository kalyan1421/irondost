// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'refund_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RefundDto _$RefundDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'amountPaise',
      'method',
      'status',
      'note',
      'createdAt',
      'processedAt',
      'failureReason',
    ],
    disallowNullValues: const [
      'id',
      'amountPaise',
      'method',
      'status',
      'note',
      'createdAt',
    ],
  );
  return RefundDto(
    id: json['id'] as String,
    amountPaise: json['amountPaise'] as num,
    method: RefundDto._read_method(json['method']),
    status: RefundDto._read_status(json['status']),
    note: json['note'] as String,
    createdAt: RefundDto._read_createdAt(json['createdAt']),
    processedAt: RefundDto._read_processedAt(json['processedAt']),
    failureReason: json['failureReason'] as String?,
    createdBy: json['createdBy'] == null
        ? null
        : RefundDtoCreatedBy.fromJson(
            json['createdBy'] as Map<String, dynamic>,
          ),
    additionalProperties:
        RefundDto._extras(json, 'additionalProperties') == null
        ? const {}
        : RefundDto._readExtras(
            RefundDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RefundDtoToJson(RefundDto instance) => <String, dynamic>{
  'id': instance.id,
  'amountPaise': instance.amountPaise,
  'method': ?RefundDto._write_method(instance.method),
  'status': ?RefundDto._write_status(instance.status),
  'note': instance.note,
  'createdAt': ?RefundDto._write_createdAt(instance.createdAt),
  'processedAt': RefundDto._write_processedAt(instance.processedAt),
  'failureReason': instance.failureReason,
  'createdBy': ?instance.createdBy?.toJson(),
};
