// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reschedule_order_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RescheduleOrderDto _$RescheduleOrderDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'pickupDate',
      'pickupSlot',
      'deliveryDate',
      'deliverySlot',
    ],
    disallowNullValues: const [
      'pickupDate',
      'pickupSlot',
      'deliveryDate',
      'deliverySlot',
    ],
  );
  return RescheduleOrderDto(
    pickupDate: json['pickupDate'] as String,
    pickupSlot: RescheduleOrderDto._read_pickupSlot(json['pickupSlot']),
    deliveryDate: json['deliveryDate'] as String,
    deliverySlot: RescheduleOrderDto._read_deliverySlot(json['deliverySlot']),
    additionalProperties:
        RescheduleOrderDto._extras(json, 'additionalProperties') == null
        ? const {}
        : RescheduleOrderDto._readExtras(
            RescheduleOrderDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RescheduleOrderDtoToJson(RescheduleOrderDto instance) =>
    <String, dynamic>{
      'pickupDate': instance.pickupDate,
      'pickupSlot': ?RescheduleOrderDto._write_pickupSlot(instance.pickupSlot),
      'deliveryDate': instance.deliveryDate,
      'deliverySlot': ?RescheduleOrderDto._write_deliverySlot(
        instance.deliverySlot,
      ),
    };
