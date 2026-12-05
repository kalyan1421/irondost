// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_adjustment_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrderAdjustmentDto _$OrderAdjustmentDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'status',
      'reason',
      'oldTotalPaise',
      'newTotalPaise',
      'subtotalPaise',
      'discountPaise',
      'deliveryFeePaise',
      'expressFeePaise',
      'itemsBefore',
      'itemsAfter',
      'expiresAt',
      'decidedAt',
      'createdAt',
    ],
    disallowNullValues: const [
      'id',
      'status',
      'reason',
      'oldTotalPaise',
      'newTotalPaise',
      'subtotalPaise',
      'discountPaise',
      'deliveryFeePaise',
      'expressFeePaise',
      'itemsBefore',
      'itemsAfter',
      'expiresAt',
      'createdAt',
    ],
  );
  return OrderAdjustmentDto(
    id: json['id'] as String,
    status: OrderAdjustmentDto._read_status(json['status']),
    reason: json['reason'] as String,
    oldTotalPaise: json['oldTotalPaise'] as num,
    newTotalPaise: json['newTotalPaise'] as num,
    subtotalPaise: json['subtotalPaise'] as num,
    discountPaise: json['discountPaise'] as num,
    deliveryFeePaise: json['deliveryFeePaise'] as num,
    expressFeePaise: json['expressFeePaise'] as num,
    itemsBefore: (json['itemsBefore'] as List<dynamic>)
        .map((e) => AdjustmentLineDto.fromJson(e as Map<String, dynamic>))
        .toList(),
    itemsAfter: (json['itemsAfter'] as List<dynamic>)
        .map((e) => AdjustmentLineDto.fromJson(e as Map<String, dynamic>))
        .toList(),
    expiresAt: OrderAdjustmentDto._read_expiresAt(json['expiresAt']),
    decidedAt: OrderAdjustmentDto._read_decidedAt(json['decidedAt']),
    createdAt: OrderAdjustmentDto._read_createdAt(json['createdAt']),
    additionalProperties:
        OrderAdjustmentDto._extras(json, 'additionalProperties') == null
        ? const {}
        : OrderAdjustmentDto._readExtras(
            OrderAdjustmentDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$OrderAdjustmentDtoToJson(OrderAdjustmentDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'status': ?OrderAdjustmentDto._write_status(instance.status),
      'reason': instance.reason,
      'oldTotalPaise': instance.oldTotalPaise,
      'newTotalPaise': instance.newTotalPaise,
      'subtotalPaise': instance.subtotalPaise,
      'discountPaise': instance.discountPaise,
      'deliveryFeePaise': instance.deliveryFeePaise,
      'expressFeePaise': instance.expressFeePaise,
      'itemsBefore': instance.itemsBefore.map((e) => e.toJson()).toList(),
      'itemsAfter': instance.itemsAfter.map((e) => e.toJson()).toList(),
      'expiresAt': ?OrderAdjustmentDto._write_expiresAt(instance.expiresAt),
      'decidedAt': OrderAdjustmentDto._write_decidedAt(instance.decidedAt),
      'createdAt': ?OrderAdjustmentDto._write_createdAt(instance.createdAt),
    };
