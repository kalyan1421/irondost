// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_promotion_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UpdatePromotionDto _$UpdatePromotionDtoFromJson(Map<String, dynamic> json) =>
    UpdatePromotionDto(
      minOrderPaise: json['minOrderPaise'] as num? ?? 0,
      isActive: json['isActive'] as bool? ?? true,
      code: json['code'] as String?,
      title: json['title'] as String?,
      description: json['description'] as String?,
      discountType: json['discountType'] == null
          ? null
          : DiscountType.fromJson(json['discountType'] as String),
      discountValue: json['discountValue'] as num?,
      maxDiscountPaise: json['maxDiscountPaise'] as num?,
      perCustomerLimit: json['perCustomerLimit'] as num?,
      maxRedemptions: json['maxRedemptions'] as num?,
      validFrom: json['validFrom'] == null
          ? null
          : DateTime.parse(json['validFrom'] as String),
      validTo: json['validTo'] == null
          ? null
          : DateTime.parse(json['validTo'] as String),
      imageUrl: json['imageUrl'] as String?,
    );

Map<String, dynamic> _$UpdatePromotionDtoToJson(UpdatePromotionDto instance) =>
    <String, dynamic>{
      'code': ?instance.code,
      'title': ?instance.title,
      'description': ?instance.description,
      'discountType': ?instance.discountType,
      'discountValue': ?instance.discountValue,
      'minOrderPaise': instance.minOrderPaise,
      'maxDiscountPaise': ?instance.maxDiscountPaise,
      'perCustomerLimit': ?instance.perCustomerLimit,
      'maxRedemptions': ?instance.maxRedemptions,
      'validFrom': ?instance.validFrom?.toIso8601String(),
      'validTo': ?instance.validTo?.toIso8601String(),
      'imageUrl': ?instance.imageUrl,
      'isActive': instance.isActive,
    };
