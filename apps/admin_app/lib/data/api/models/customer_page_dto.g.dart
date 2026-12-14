// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'customer_page_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CustomerPageDto _$CustomerPageDtoFromJson(Map<String, dynamic> json) =>
    CustomerPageDto(
      items: (json['items'] as List<dynamic>)
          .map((e) => CustomerListItemDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      page: json['page'] as num,
      pageSize: json['pageSize'] as num,
      total: json['total'] as num,
    );

Map<String, dynamic> _$CustomerPageDtoToJson(CustomerPageDto instance) =>
    <String, dynamic>{
      'items': instance.items,
      'page': instance.page,
      'pageSize': instance.pageSize,
      'total': instance.total,
    };
