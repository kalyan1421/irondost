// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'place_order_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PlaceOrderDto _$PlaceOrderDtoFromJson(Map<String, dynamic> json) =>
    PlaceOrderDto(
      items: (json['items'] as List<dynamic>)
          .map((e) => OrderLineInput.fromJson(e as Map<String, dynamic>))
          .toList(),
      pickupDate: json['pickupDate'] as String,
      pickupSlot: TimeSlot.fromJson(json['pickupSlot'] as String),
      deliveryDate: json['deliveryDate'] as String,
      deliverySlot: TimeSlot.fromJson(json['deliverySlot'] as String),
      pickupAddressId: json['pickupAddressId'] as String,
      paymentMethod: PaymentMethod.fromJson(json['paymentMethod'] as String),
      express: json['express'] as bool? ?? false,
      promoCode: json['promoCode'] as String?,
      referralCode: json['referralCode'] as String?,
      deliveryAddressId: json['deliveryAddressId'] as String?,
      holdUntilPaid: json['holdUntilPaid'] as bool?,
      instructions: json['instructions'] as String?,
      careNote: json['careNote'] as String?,
      carePhotoUrls: (json['carePhotoUrls'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
    );

Map<String, dynamic> _$PlaceOrderDtoToJson(PlaceOrderDto instance) =>
    <String, dynamic>{
      'items': instance.items,
      'promoCode': instance.promoCode,
      'referralCode': instance.referralCode,
      'express': instance.express,
      'pickupDate': instance.pickupDate,
      'pickupSlot': instance.pickupSlot,
      'deliveryDate': instance.deliveryDate,
      'deliverySlot': instance.deliverySlot,
      'pickupAddressId': instance.pickupAddressId,
      'deliveryAddressId': instance.deliveryAddressId,
      'paymentMethod': instance.paymentMethod,
      'holdUntilPaid': instance.holdUntilPaid,
      'instructions': instance.instructions,
      'careNote': instance.careNote,
      'carePhotoUrls': instance.carePhotoUrls,
    };
