// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'ledger_amount_dto.dart';

part 'ledger_totals_dto.g.dart';

@JsonSerializable()
class LedgerTotalsDto {
  const LedgerTotalsDto({
    required this.captured,
    required this.refunded,
    required this.refundPending,
    required this.failed,
  });

  factory LedgerTotalsDto.fromJson(Map<String, Object?> json) =>
      _$LedgerTotalsDtoFromJson(json);

  /// Payments with status CAPTURED
  final LedgerAmountDto captured;

  /// Refunds with status PROCESSED
  final LedgerAmountDto refunded;

  /// Refunds with status PENDING
  final LedgerAmountDto refundPending;

  /// Payments and refunds with status FAILED
  final LedgerAmountDto failed;

  Map<String, Object?> toJson() => _$LedgerTotalsDtoToJson(this);
}
