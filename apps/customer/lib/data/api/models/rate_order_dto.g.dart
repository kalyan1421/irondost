// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rate_order_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RateOrderDto _$RateOrderDtoFromJson(Map<String, dynamic> json) => RateOrderDto(
  stars: json['stars'] as num,
  comment: json['comment'] as String?,
  tags: (json['tags'] as List<dynamic>?)
      ?.map((e) => RatingTag.fromJson(e as String))
      .toList(),
);

Map<String, dynamic> _$RateOrderDtoToJson(RateOrderDto instance) =>
    <String, dynamic>{
      'stars': instance.stars,
      'comment': instance.comment,
      'tags': instance.tags,
    };
