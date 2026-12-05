// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_rating_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrderRatingDto _$OrderRatingDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['stars', 'comment', 'createdAt', 'updatedAt'],
    disallowNullValues: const ['stars', 'createdAt', 'updatedAt'],
  );
  return OrderRatingDto(
    stars: json['stars'] as num,
    comment: json['comment'] as String?,
    createdAt: OrderRatingDto._read_createdAt(json['createdAt']),
    updatedAt: OrderRatingDto._read_updatedAt(json['updatedAt']),
    additionalProperties:
        OrderRatingDto._extras(json, 'additionalProperties') == null
        ? const {}
        : OrderRatingDto._readExtras(
            OrderRatingDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$OrderRatingDtoToJson(OrderRatingDto instance) =>
    <String, dynamic>{
      'stars': instance.stars,
      'comment': instance.comment,
      'createdAt': ?OrderRatingDto._write_createdAt(instance.createdAt),
      'updatedAt': ?OrderRatingDto._write_updatedAt(instance.updatedAt),
    };
