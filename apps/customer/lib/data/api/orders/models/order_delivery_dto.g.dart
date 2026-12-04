// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_delivery_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrderDeliveryDto _$OrderDeliveryDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['photos'],
    disallowNullValues: const ['photos'],
  );
  return OrderDeliveryDto(
    photos: (json['photos'] as List<dynamic>)
        .map((e) => DeliveryPhotoDto.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        OrderDeliveryDto._extras(json, 'additionalProperties') == null
        ? const {}
        : OrderDeliveryDto._readExtras(
            OrderDeliveryDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$OrderDeliveryDtoToJson(OrderDeliveryDto instance) =>
    <String, dynamic>{
      'photos': instance.photos.map((e) => e.toJson()).toList(),
    };
