// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_promotion_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreatePromotionDto _$CreatePromotionDtoFromJson(Map<String, dynamic> json) =>
    CreatePromotionDto(
      code: json['code'] as String,
      title: json['title'] as String,
      discountType: DiscountType.fromJson(json['discountType'] as String),
      discountValue: json['discountValue'] as num,
      validFrom: DateTime.parse(json['validFrom'] as String),
      validTo: DateTime.parse(json['validTo'] as String),
      minOrderPaise: json['minOrderPaise'] as num? ?? 0,
      isActive: json['isActive'] as bool? ?? true,
      description: json['description'] as String?,
      maxDiscountPaise: json['maxDiscountPaise'] as num?,
      perCustomerLimit: json['perCustomerLimit'] as num?,
      maxRedemptions: json['maxRedemptions'] as num?,
      imageUrl: json['imageUrl'] as String?,
    );

Map<String, dynamic> _$CreatePromotionDtoToJson(CreatePromotionDto instance) =>
    <String, dynamic>{
      'code': instance.code,
      'title': instance.title,
      'description': ?instance.description,
      'discountType': instance.discountType,
      'discountValue': instance.discountValue,
      'minOrderPaise': instance.minOrderPaise,
      'maxDiscountPaise': ?instance.maxDiscountPaise,
      'perCustomerLimit': ?instance.perCustomerLimit,
      'maxRedemptions': ?instance.maxRedemptions,
      'validFrom': instance.validFrom.toIso8601String(),
      'validTo': instance.validTo.toIso8601String(),
      'imageUrl': ?instance.imageUrl,
      'isActive': instance.isActive,
    };
