// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lapsed_customer_page_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LapsedCustomerPageDto _$LapsedCustomerPageDtoFromJson(
  Map<String, dynamic> json,
) => LapsedCustomerPageDto(
  items: (json['items'] as List<dynamic>)
      .map((e) => LapsedCustomerDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  page: json['page'] as num,
  pageSize: json['pageSize'] as num,
  total: json['total'] as num,
);

Map<String, dynamic> _$LapsedCustomerPageDtoToJson(
  LapsedCustomerPageDto instance,
) => <String, dynamic>{
  'items': instance.items,
  'page': instance.page,
  'pageSize': instance.pageSize,
  'total': instance.total,
};
