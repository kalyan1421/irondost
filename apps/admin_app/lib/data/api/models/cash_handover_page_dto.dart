// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'cash_handover_dto.dart';

part 'cash_handover_page_dto.g.dart';

@JsonSerializable()
class CashHandoverPageDto {
  const CashHandoverPageDto({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
    required this.pendingPaise,
  });

  factory CashHandoverPageDto.fromJson(Map<String, Object?> json) =>
      _$CashHandoverPageDtoFromJson(json);

  final List<CashHandoverDto> items;
  final num page;
  final num pageSize;
  final num total;

  /// All PENDING handovers' amounts added up, whatever the filters.
  final num pendingPaise;

  Map<String, Object?> toJson() => _$CashHandoverPageDtoToJson(this);
}
