// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'checkout_prefill_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CheckoutPrefillDto _$CheckoutPrefillDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(json, requiredKeys: const ['name', 'contact', 'email']);
  return CheckoutPrefillDto(
    name: json['name'] as String?,
    contact: json['contact'] as String?,
    email: json['email'] as String?,
    additionalProperties:
        CheckoutPrefillDto._extras(json, 'additionalProperties') == null
        ? const {}
        : CheckoutPrefillDto._readExtras(
            CheckoutPrefillDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CheckoutPrefillDtoToJson(CheckoutPrefillDto instance) =>
    <String, dynamic>{
      'name': instance.name,
      'contact': instance.contact,
      'email': instance.email,
    };
