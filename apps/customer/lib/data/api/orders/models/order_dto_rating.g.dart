// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_dto_rating.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrderDtoRating _$OrderDtoRatingFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['stars', 'comment', 'createdAt', 'updatedAt'],
    disallowNullValues: const ['stars', 'createdAt', 'updatedAt'],
  );
  return OrderDtoRating(
    stars: json['stars'] as num,
    comment: json['comment'] as String?,
    createdAt: OrderDtoRating._read_createdAt(json['createdAt']),
    updatedAt: OrderDtoRating._read_updatedAt(json['updatedAt']),
    additionalProperties:
        OrderDtoRating._extras(json, 'additionalProperties') == null
        ? const {}
        : OrderDtoRating._readExtras(
            OrderDtoRating._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$OrderDtoRatingToJson(OrderDtoRating instance) =>
    <String, dynamic>{
      'stars': instance.stars,
      'comment': instance.comment,
      'createdAt': ?OrderDtoRating._write_createdAt(instance.createdAt),
      'updatedAt': ?OrderDtoRating._write_updatedAt(instance.updatedAt),
    };
