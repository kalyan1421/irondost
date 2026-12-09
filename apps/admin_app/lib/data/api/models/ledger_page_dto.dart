// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'ledger_entry_dto.dart';
import 'ledger_totals_dto.dart';

part 'ledger_page_dto.g.dart';

@JsonSerializable()
class LedgerPageDto {
  const LedgerPageDto({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
    required this.totals,
  });

  factory LedgerPageDto.fromJson(Map<String, Object?> json) =>
      _$LedgerPageDtoFromJson(json);

  final List<LedgerEntryDto> items;
  final num page;
  final num pageSize;

  /// Entries the filters match
  final num total;
  final LedgerTotalsDto totals;

  Map<String, Object?> toJson() => _$LedgerPageDtoToJson(this);
}
