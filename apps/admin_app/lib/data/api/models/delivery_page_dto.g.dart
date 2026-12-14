// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delivery_page_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DeliveryPageDto _$DeliveryPageDtoFromJson(Map<String, dynamic> json) =>
    DeliveryPageDto(
      items: (json['items'] as List<dynamic>)
          .map((e) => DeliveryDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      page: json['page'] as num,
      pageSize: json['pageSize'] as num,
      total: json['total'] as num,
    );

Map<String, dynamic> _$DeliveryPageDtoToJson(DeliveryPageDto instance) =>
    <String, dynamic>{
      'items': instance.items,
      'page': instance.page,
      'pageSize': instance.pageSize,
      'total': instance.total,
    };
