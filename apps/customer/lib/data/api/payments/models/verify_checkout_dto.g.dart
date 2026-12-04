// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'verify_checkout_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

VerifyCheckoutDto _$VerifyCheckoutDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'razorpayOrderId',
      'razorpayPaymentId',
      'razorpaySignature',
    ],
    disallowNullValues: const [
      'razorpayOrderId',
      'razorpayPaymentId',
      'razorpaySignature',
    ],
  );
  return VerifyCheckoutDto(
    razorpayOrderId: json['razorpayOrderId'] as String,
    razorpayPaymentId: json['razorpayPaymentId'] as String,
    razorpaySignature: json['razorpaySignature'] as String,
    additionalProperties:
        VerifyCheckoutDto._extras(json, 'additionalProperties') == null
        ? const {}
        : VerifyCheckoutDto._readExtras(
            VerifyCheckoutDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$VerifyCheckoutDtoToJson(VerifyCheckoutDto instance) =>
    <String, dynamic>{
      'razorpayOrderId': instance.razorpayOrderId,
      'razorpayPaymentId': instance.razorpayPaymentId,
      'razorpaySignature': instance.razorpaySignature,
    };
