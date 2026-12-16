// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_place_order_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminPlaceOrderDto _$AdminPlaceOrderDtoFromJson(Map<String, dynamic> json) =>
    AdminPlaceOrderDto(
      items: (json['items'] as List<dynamic>)
          .map((e) => OrderLineInput.fromJson(e as Map<String, dynamic>))
          .toList(),
      pickupDate: json['pickupDate'] as String,
      pickupSlot: TimeSlot.fromJson(json['pickupSlot'] as String),
      deliveryDate: json['deliveryDate'] as String,
      deliverySlot: TimeSlot.fromJson(json['deliverySlot'] as String),
      pickupAddressId: json['pickupAddressId'] as String,
      paymentMethod: PaymentMethod.fromJson(json['paymentMethod'] as String),
      customerId: json['customerId'] as String,
      express: json['express'] as bool? ?? false,
      promoCode: json['promoCode'] as String?,
      referralCode: json['referralCode'] as String?,
      deliveryAddressId: json['deliveryAddressId'] as String?,
      holdUntilPaid: json['holdUntilPaid'] as bool?,
      instructions: json['instructions'] as String?,
      careNote: json['careNote'] as String?,
      ignoreDues: json['ignoreDues'] as bool?,
      ignoreDuesReason: json['ignoreDuesReason'] as String?,
      outsideAreaReason: json['outsideAreaReason'] as String?,
      capacityOverrideReason: json['capacityOverrideReason'] as String?,
    );

Map<String, dynamic> _$AdminPlaceOrderDtoToJson(AdminPlaceOrderDto instance) =>
    <String, dynamic>{
      'items': instance.items,
      'promoCode': ?instance.promoCode,
      'referralCode': ?instance.referralCode,
      'express': instance.express,
      'pickupDate': instance.pickupDate,
      'pickupSlot': instance.pickupSlot,
      'deliveryDate': instance.deliveryDate,
      'deliverySlot': instance.deliverySlot,
      'pickupAddressId': instance.pickupAddressId,
      'deliveryAddressId': ?instance.deliveryAddressId,
      'paymentMethod': instance.paymentMethod,
      'holdUntilPaid': ?instance.holdUntilPaid,
      'instructions': ?instance.instructions,
      'careNote': ?instance.careNote,
      'customerId': instance.customerId,
      'ignoreDues': ?instance.ignoreDues,
      'ignoreDuesReason': ?instance.ignoreDuesReason,
      'outsideAreaReason': ?instance.outsideAreaReason,
      'capacityOverrideReason': ?instance.capacityOverrideReason,
    };
