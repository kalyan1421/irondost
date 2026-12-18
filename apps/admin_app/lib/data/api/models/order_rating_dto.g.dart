// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_rating_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrderRatingDto _$OrderRatingDtoFromJson(Map<String, dynamic> json) =>
    OrderRatingDto(
      stars: json['stars'] as num,
      comment: json['comment'] as String?,
      tags: (json['tags'] as List<dynamic>)
          .map((e) => RatingTag.fromJson(e as String))
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$OrderRatingDtoToJson(OrderRatingDto instance) =>
    <String, dynamic>{
      'stars': instance.stars,
      'comment': ?instance.comment,
      'tags': instance.tags,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
