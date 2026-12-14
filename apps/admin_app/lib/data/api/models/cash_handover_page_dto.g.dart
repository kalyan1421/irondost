// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cash_handover_page_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CashHandoverPageDto _$CashHandoverPageDtoFromJson(Map<String, dynamic> json) =>
    CashHandoverPageDto(
      items: (json['items'] as List<dynamic>)
          .map((e) => CashHandoverDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      page: json['page'] as num,
      pageSize: json['pageSize'] as num,
      total: json['total'] as num,
      pendingPaise: json['pendingPaise'] as num,
    );

Map<String, dynamic> _$CashHandoverPageDtoToJson(
  CashHandoverPageDto instance,
) => <String, dynamic>{
  'items': instance.items,
  'page': instance.page,
  'pageSize': instance.pageSize,
  'total': instance.total,
  'pendingPaise': instance.pendingPaise,
};
