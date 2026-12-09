// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'discount_type.dart';
import 'promotion_kind.dart';

part 'promotion_dto.g.dart';

@JsonSerializable()
class PromotionDto {
  const PromotionDto({
    required this.id,
    required this.code,
    required this.title,
    required this.description,
    required this.discountType,
    required this.discountValue,
    required this.minOrderPaise,
    required this.maxDiscountPaise,
    required this.perCustomerLimit,
    required this.maxRedemptions,
    required this.redemptions,
    required this.remainingRedemptions,
    required this.validFrom,
    required this.validTo,
    required this.imageUrl,
    required this.isActive,
    required this.kind,
    required this.isPersonal,
  });

  factory PromotionDto.fromJson(Map<String, Object?> json) =>
      _$PromotionDtoFromJson(json);

  final String id;
  final String code;
  final String title;
  final String? description;
  final DiscountType discountType;
  final num discountValue;
  final num minOrderPaise;
  final num? maxDiscountPaise;
  final num? perCustomerLimit;
  final num? maxRedemptions;

  /// Orders that used the code, not counting cancelled ones
  final num redemptions;

  /// Uses left before the cap; null when there is no cap
  final num? remainingRedemptions;
  final DateTime validFrom;
  final DateTime validTo;
  final String? imageUrl;
  final bool isActive;

  /// PUBLIC: an ordinary code. REFERRAL_FRIEND: the system REFERRAL discount (never listed to customers).
  /// REFERRAL_REWARD: a referrer's personal code; customers only ever see their own.
  final PromotionKind kind;

  /// True for a personal reward code: only its owner can use it.
  final bool isPersonal;

  Map<String, Object?> toJson() => _$PromotionDtoToJson(this);
}
