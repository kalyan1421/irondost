// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_page_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrderPageDto _$OrderPageDtoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['items', 'page', 'pageSize', 'total'],
    disallowNullValues: const ['items', 'page', 'pageSize', 'total'],
  );
  return OrderPageDto(
    items: (json['items'] as List<dynamic>)
        .map((e) => OrderDto.fromJson(e as Map<String, dynamic>))
        .toList(),
    page: json['page'] as num,
    pageSize: json['pageSize'] as num,
    total: json['total'] as num,
    additionalProperties:
        OrderPageDto._extras(json, 'additionalProperties') == null
        ? const {}
        : OrderPageDto._readExtras(
            OrderPageDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$OrderPageDtoToJson(OrderPageDto instance) =>
    <String, dynamic>{
      'items': instance.items.map((e) => e.toJson()).toList(),
      'page': instance.page,
      'pageSize': instance.pageSize,
      'total': instance.total,
    };
