// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_rating_page_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminRatingPageDto _$AdminRatingPageDtoFromJson(Map<String, dynamic> json) =>
    AdminRatingPageDto(
      items: (json['items'] as List<dynamic>)
          .map((e) => AdminRatingDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      page: json['page'] as num,
      pageSize: json['pageSize'] as num,
      total: json['total'] as num,
      averageStars: json['averageStars'] as num?,
    );

Map<String, dynamic> _$AdminRatingPageDtoToJson(AdminRatingPageDto instance) =>
    <String, dynamic>{
      'items': instance.items,
      'page': instance.page,
      'pageSize': instance.pageSize,
      'total': instance.total,
      'averageStars': ?instance.averageStars,
    };
