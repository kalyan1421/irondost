// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'promotion_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PromotionDto _$PromotionDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'code',
      'title',
      'description',
      'discountType',
      'discountValue',
      'minOrderPaise',
      'maxDiscountPaise',
      'perCustomerLimit',
      'maxRedemptions',
      'redemptions',
      'remainingRedemptions',
      'validFrom',
      'validTo',
      'imageUrl',
      'isActive',
      'kind',
      'isPersonal',
    ],
    disallowNullValues: const [
      'id',
      'code',
      'title',
      'discountType',
      'discountValue',
      'minOrderPaise',
      'redemptions',
      'validFrom',
      'validTo',
      'isActive',
      'kind',
      'isPersonal',
    ],
  );
  return PromotionDto(
    id: json['id'] as String,
    code: json['code'] as String,
    title: json['title'] as String,
    description: json['description'] as String?,
    discountType: PromotionDto._read_discountType(json['discountType']),
    discountValue: json['discountValue'] as num,
    minOrderPaise: json['minOrderPaise'] as num,
    maxDiscountPaise: json['maxDiscountPaise'] as num?,
    perCustomerLimit: json['perCustomerLimit'] as num?,
    maxRedemptions: json['maxRedemptions'] as num?,
    redemptions: json['redemptions'] as num,
    remainingRedemptions: json['remainingRedemptions'] as num?,
    validFrom: PromotionDto._read_validFrom(json['validFrom']),
    validTo: PromotionDto._read_validTo(json['validTo']),
    imageUrl: json['imageUrl'] as String?,
    isActive: json['isActive'] as bool,
    kind: PromotionDto._read_kind(json['kind']),
    isPersonal: json['isPersonal'] as bool,
    additionalProperties:
        PromotionDto._extras(json, 'additionalProperties') == null
        ? const {}
        : PromotionDto._readExtras(
            PromotionDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PromotionDtoToJson(PromotionDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'code': instance.code,
      'title': instance.title,
      'description': instance.description,
      'discountType': ?PromotionDto._write_discountType(instance.discountType),
      'discountValue': instance.discountValue,
      'minOrderPaise': instance.minOrderPaise,
      'maxDiscountPaise': instance.maxDiscountPaise,
      'perCustomerLimit': instance.perCustomerLimit,
      'maxRedemptions': instance.maxRedemptions,
      'redemptions': instance.redemptions,
      'remainingRedemptions': instance.remainingRedemptions,
      'validFrom': ?PromotionDto._write_validFrom(instance.validFrom),
      'validTo': ?PromotionDto._write_validTo(instance.validTo),
      'imageUrl': instance.imageUrl,
      'isActive': instance.isActive,
      'kind': ?PromotionDto._write_kind(instance.kind),
      'isPersonal': instance.isPersonal,
    };
