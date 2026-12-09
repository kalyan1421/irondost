// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_referral_page_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminReferralPageDto _$AdminReferralPageDtoFromJson(
  Map<String, dynamic> json,
) => AdminReferralPageDto(
  items: (json['items'] as List<dynamic>)
      .map((e) => AdminReferralDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  page: json['page'] as num,
  pageSize: json['pageSize'] as num,
  total: json['total'] as num,
);

Map<String, dynamic> _$AdminReferralPageDtoToJson(
  AdminReferralPageDto instance,
) => <String, dynamic>{
  'items': instance.items,
  'page': instance.page,
  'pageSize': instance.pageSize,
  'total': instance.total,
};
