// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ledger_page_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LedgerPageDto _$LedgerPageDtoFromJson(Map<String, dynamic> json) =>
    LedgerPageDto(
      items: (json['items'] as List<dynamic>)
          .map((e) => LedgerEntryDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      page: json['page'] as num,
      pageSize: json['pageSize'] as num,
      total: json['total'] as num,
      totals: LedgerTotalsDto.fromJson(json['totals'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$LedgerPageDtoToJson(LedgerPageDto instance) =>
    <String, dynamic>{
      'items': instance.items,
      'page': instance.page,
      'pageSize': instance.pageSize,
      'total': instance.total,
      'totals': instance.totals,
    };
