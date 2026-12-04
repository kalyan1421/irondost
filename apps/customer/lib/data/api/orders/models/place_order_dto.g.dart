// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'place_order_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PlaceOrderDto _$PlaceOrderDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'items',
      'pickupDate',
      'pickupSlot',
      'deliveryDate',
      'deliverySlot',
      'pickupAddressId',
      'paymentMethod',
    ],
    disallowNullValues: const [
      'items',
      'promoCode',
      'referralCode',
      'express',
      'pickupDate',
      'pickupSlot',
      'deliveryDate',
      'deliverySlot',
      'pickupAddressId',
      'deliveryAddressId',
      'paymentMethod',
      'instructions',
      'careNote',
      'carePhotoUrls',
    ],
  );
  return PlaceOrderDto(
    items: (json['items'] as List<dynamic>)
        .map((e) => OrderLineInput.fromJson(e as Map<String, dynamic>))
        .toList(),
    promoCode: json['promoCode'] as String?,
    referralCode: json['referralCode'] as String?,
    express: PlaceOrderDto._presentValue(json, 'express') == null
        ? false
        : PlaceOrderDto._read_express(
            PlaceOrderDto._presentValue(json, 'express') as Object,
          ),
    pickupDate: json['pickupDate'] as String,
    pickupSlot: PlaceOrderDto._read_pickupSlot(json['pickupSlot']),
    deliveryDate: json['deliveryDate'] as String,
    deliverySlot: PlaceOrderDto._read_deliverySlot(json['deliverySlot']),
    pickupAddressId: json['pickupAddressId'] as String,
    deliveryAddressId: json['deliveryAddressId'] as String?,
    paymentMethod: PlaceOrderDto._read_paymentMethod(json['paymentMethod']),
    instructions: json['instructions'] as String?,
    careNote: json['careNote'] as String?,
    carePhotoUrls: (json['carePhotoUrls'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    additionalProperties:
        PlaceOrderDto._extras(json, 'additionalProperties') == null
        ? const {}
        : PlaceOrderDto._readExtras(
            PlaceOrderDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PlaceOrderDtoToJson(
  PlaceOrderDto instance,
) => <String, dynamic>{
  'items': instance.items.map((e) => e.toJson()).toList(),
  'promoCode': ?instance.promoCode,
  'referralCode': ?instance.referralCode,
  'express': ?PlaceOrderDto._write_express(instance.express),
  'pickupDate': instance.pickupDate,
  'pickupSlot': ?PlaceOrderDto._write_pickupSlot(instance.pickupSlot),
  'deliveryDate': instance.deliveryDate,
  'deliverySlot': ?PlaceOrderDto._write_deliverySlot(instance.deliverySlot),
  'pickupAddressId': instance.pickupAddressId,
  'deliveryAddressId': ?instance.deliveryAddressId,
  'paymentMethod': ?PlaceOrderDto._write_paymentMethod(instance.paymentMethod),
  'instructions': ?instance.instructions,
  'careNote': ?instance.careNote,
  'carePhotoUrls': ?instance.carePhotoUrls,
};
