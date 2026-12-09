// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'low_rating_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LowRatingDto _$LowRatingDtoFromJson(Map<String, dynamic> json) => LowRatingDto(
  orderId: json['orderId'] as String,
  orderNumber: json['orderNumber'] as String,
  stars: json['stars'] as num,
  comment: json['comment'] as String?,
  customerName: json['customerName'] as String?,
  createdAt: DateTime.parse(json['createdAt'] as String),
);

Map<String, dynamic> _$LowRatingDtoToJson(LowRatingDto instance) =>
    <String, dynamic>{
      'orderId': instance.orderId,
      'orderNumber': instance.orderNumber,
      'stars': instance.stars,
      'comment': ?instance.comment,
      'customerName': ?instance.customerName,
      'createdAt': instance.createdAt.toIso8601String(),
    };
