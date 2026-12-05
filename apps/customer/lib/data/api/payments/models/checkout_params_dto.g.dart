// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'checkout_params_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CheckoutParamsDto _$CheckoutParamsDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'keyId',
      'razorpayOrderId',
      'amountPaise',
      'currency',
      'orderNumber',
      'prefill',
    ],
    disallowNullValues: const [
      'keyId',
      'razorpayOrderId',
      'amountPaise',
      'currency',
      'orderNumber',
      'prefill',
    ],
  );
  return CheckoutParamsDto(
    keyId: json['keyId'] as String,
    razorpayOrderId: json['razorpayOrderId'] as String,
    amountPaise: json['amountPaise'] as num,
    currency: CheckoutParamsDto._read_currency(json['currency']),
    orderNumber: json['orderNumber'] as String,
    prefill: CheckoutPrefillDto.fromJson(
      json['prefill'] as Map<String, dynamic>,
    ),
    additionalProperties:
        CheckoutParamsDto._extras(json, 'additionalProperties') == null
        ? const {}
        : CheckoutParamsDto._readExtras(
            CheckoutParamsDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CheckoutParamsDtoToJson(CheckoutParamsDto instance) =>
    <String, dynamic>{
      'keyId': instance.keyId,
      'razorpayOrderId': instance.razorpayOrderId,
      'amountPaise': instance.amountPaise,
      'currency': ?CheckoutParamsDto._write_currency(instance.currency),
      'orderNumber': instance.orderNumber,
      'prefill': instance.prefill.toJson(),
    };
