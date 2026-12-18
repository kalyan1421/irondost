// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'rating_party_dto.dart';
import 'rating_tag.dart';

part 'admin_rating_dto.g.dart';

@JsonSerializable()
class AdminRatingDto {
  const AdminRatingDto({
    required this.id,
    required this.orderId,
    required this.orderNumber,
    required this.stars,
    required this.comment,
    required this.tags,
    required this.customer,
    required this.pickupDriver,
    required this.deliveryDriver,
    required this.createdAt,
    required this.updatedAt,
  });
  
  factory AdminRatingDto.fromJson(Map<String, Object?> json) => _$AdminRatingDtoFromJson(json);
  
  final String id;
  final String orderId;
  final String orderNumber;
  final num stars;
  final String? comment;
  final List<RatingTag> tags;
  final RatingPartyDto customer;
  final RatingPartyDto? pickupDriver;
  final RatingPartyDto? deliveryDriver;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, Object?> toJson() => _$AdminRatingDtoToJson(this);
}
