// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment_status_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PaymentStatusDto _$PaymentStatusDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['paymentStatus'],
    disallowNullValues: const ['paymentStatus'],
  );
  return PaymentStatusDto(
    paymentStatus: json['paymentStatus'] as String,
    additionalProperties:
        PaymentStatusDto._extras(json, 'additionalProperties') == null
        ? const {}
        : PaymentStatusDto._readExtras(
            PaymentStatusDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PaymentStatusDtoToJson(PaymentStatusDto instance) =>
    <String, dynamic>{'paymentStatus': instance.paymentStatus};
