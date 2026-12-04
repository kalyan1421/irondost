// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rate_order_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RateOrderDto _$RateOrderDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['stars'],
    disallowNullValues: const ['stars', 'comment'],
  );
  return RateOrderDto(
    stars: json['stars'] as num,
    comment: json['comment'] as String?,
    additionalProperties:
        RateOrderDto._extras(json, 'additionalProperties') == null
        ? const {}
        : RateOrderDto._readExtras(
            RateOrderDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RateOrderDtoToJson(RateOrderDto instance) =>
    <String, dynamic>{'stars': instance.stars, 'comment': ?instance.comment};
