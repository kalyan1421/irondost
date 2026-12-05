// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cancel_order_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CancelOrderDto _$CancelOrderDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['reason']);
  return CancelOrderDto(
    reason: json['reason'] as String?,
    additionalProperties:
        CancelOrderDto._extras(json, 'additionalProperties') == null
        ? const {}
        : CancelOrderDto._readExtras(
            CancelOrderDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CancelOrderDtoToJson(CancelOrderDto instance) =>
    <String, dynamic>{'reason': ?instance.reason};
