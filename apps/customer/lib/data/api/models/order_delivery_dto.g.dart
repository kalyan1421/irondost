// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_delivery_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrderDeliveryDto _$OrderDeliveryDtoFromJson(Map<String, dynamic> json) =>
    OrderDeliveryDto(
      photos: (json['photos'] as List<dynamic>)
          .map((e) => DeliveryPhotoDto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$OrderDeliveryDtoToJson(OrderDeliveryDto instance) =>
    <String, dynamic>{'photos': instance.photos};
