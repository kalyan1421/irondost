// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'discount_type.dart';

part 'create_promotion_dto.g.dart';

@JsonSerializable()
class CreatePromotionDto {
  const CreatePromotionDto({
    required this.code,
    required this.title,
    required this.discountType,
    required this.discountValue,
    required this.validFrom,
    required this.validTo,
    this.minOrderPaise = 0,
    this.isActive = true,
    this.description,
    this.maxDiscountPaise,
    this.perCustomerLimit,
    this.maxRedemptions,
    this.imageUrl,
  });

  factory CreatePromotionDto.fromJson(Map<String, Object?> json) =>
      _$CreatePromotionDtoFromJson(json);

  final String code;
  final String title;
  final String? description;
  final DiscountType discountType;

  /// PERCENT: 1–100. FLAT: amount in paise.
  final num discountValue;
  final num minOrderPaise;
  final num? maxDiscountPaise;

  /// How many times one customer can use it
  final num? perCustomerLimit;

  /// How many times it can be used in total, by everyone
  final num? maxRedemptions;
  final DateTime validFrom;
  final DateTime validTo;
  final String? imageUrl;
  final bool isActive;

  Map<String, Object?> toJson() => _$CreatePromotionDtoToJson(this);
}
