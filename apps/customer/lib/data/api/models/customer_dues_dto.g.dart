// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'customer_dues_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CustomerDuesDto _$CustomerDuesDtoFromJson(Map<String, dynamic> json) =>
    CustomerDuesDto(
      items: (json['items'] as List<dynamic>)
          .map((e) => CustomerDueDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalDuePaise: json['totalDuePaise'] as num,
    );

Map<String, dynamic> _$CustomerDuesDtoToJson(CustomerDuesDto instance) =>
    <String, dynamic>{
      'items': instance.items,
      'totalDuePaise': instance.totalDuePaise,
    };
