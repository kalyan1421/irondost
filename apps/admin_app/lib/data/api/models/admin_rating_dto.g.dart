// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_rating_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminRatingDto _$AdminRatingDtoFromJson(
  Map<String, dynamic> json,
) => AdminRatingDto(
  id: json['id'] as String,
  orderId: json['orderId'] as String,
  orderNumber: json['orderNumber'] as String,
  stars: json['stars'] as num,
  comment: json['comment'] as String?,
  tags: (json['tags'] as List<dynamic>)
      .map((e) => RatingTag.fromJson(e as String))
      .toList(),
  customer: RatingPartyDto.fromJson(json['customer'] as Map<String, dynamic>),
  pickupDriver: json['pickupDriver'] == null
      ? null
      : RatingPartyDto.fromJson(json['pickupDriver'] as Map<String, dynamic>),
  deliveryDriver: json['deliveryDriver'] == null
      ? null
      : RatingPartyDto.fromJson(json['deliveryDriver'] as Map<String, dynamic>),
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$AdminRatingDtoToJson(AdminRatingDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'orderId': instance.orderId,
      'orderNumber': instance.orderNumber,
      'stars': instance.stars,
      'comment': ?instance.comment,
      'tags': instance.tags,
      'customer': instance.customer,
      'pickupDriver': ?instance.pickupDriver,
      'deliveryDriver': ?instance.deliveryDriver,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
