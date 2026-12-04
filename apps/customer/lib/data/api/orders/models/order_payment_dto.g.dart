// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_payment_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrderPaymentDto _$OrderPaymentDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'provider',
      'amountPaise',
      'reference',
      'capturedAt',
    ],
    disallowNullValues: const ['id', 'provider', 'amountPaise', 'capturedAt'],
  );
  return OrderPaymentDto(
    id: json['id'] as String,
    provider: OrderPaymentDto._read_provider(json['provider']),
    amountPaise: json['amountPaise'] as num,
    reference: json['reference'] as String?,
    capturedAt: OrderPaymentDto._read_capturedAt(json['capturedAt']),
    additionalProperties:
        OrderPaymentDto._extras(json, 'additionalProperties') == null
        ? const {}
        : OrderPaymentDto._readExtras(
            OrderPaymentDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$OrderPaymentDtoToJson(OrderPaymentDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'provider': ?OrderPaymentDto._write_provider(instance.provider),
      'amountPaise': instance.amountPaise,
      'reference': instance.reference,
      'capturedAt': ?OrderPaymentDto._write_capturedAt(instance.capturedAt),
    };
