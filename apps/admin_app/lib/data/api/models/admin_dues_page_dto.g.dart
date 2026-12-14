// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_dues_page_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminDuesPageDto _$AdminDuesPageDtoFromJson(Map<String, dynamic> json) =>
    AdminDuesPageDto(
      items: (json['items'] as List<dynamic>)
          .map((e) => AdminDueDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      page: json['page'] as num,
      pageSize: json['pageSize'] as num,
      total: json['total'] as num,
      totalDuePaise: json['totalDuePaise'] as num,
    );

Map<String, dynamic> _$AdminDuesPageDtoToJson(AdminDuesPageDto instance) =>
    <String, dynamic>{
      'items': instance.items,
      'page': instance.page,
      'pageSize': instance.pageSize,
      'total': instance.total,
      'totalDuePaise': instance.totalDuePaise,
    };
