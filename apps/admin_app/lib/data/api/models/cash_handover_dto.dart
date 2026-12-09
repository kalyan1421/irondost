// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'cash_collection_dto.dart';
import 'cash_handover_method.dart';
import 'cash_handover_status.dart';
import 'person_ref_dto.dart';
import 'staff_ref_dto.dart';

part 'cash_handover_dto.g.dart';

@JsonSerializable()
class CashHandoverDto {
  const CashHandoverDto({
    required this.id,
    required this.driver,
    required this.businessDate,
    required this.amountPaise,
    required this.status,
    required this.method,
    required this.receivedAmountPaise,
    required this.receivedAt,
    required this.note,
    required this.createdAt,
    required this.collections,
    this.receivedBy,
  });

  factory CashHandoverDto.fromJson(Map<String, Object?> json) =>
      _$CashHandoverDtoFromJson(json);

  final String id;

  /// The partner who handed it over.
  final PersonRefDto driver;

  /// IST calendar day it was handed over (YYYY-MM-DD).
  final String businessDate;

  /// The sum of the cash payments it covers.
  final num amountPaise;
  final CashHandoverStatus status;

  /// How the partner gave the money to the shop: the cash itself, or a UPI transfer of the same amount.
  final CashHandoverMethod method;

  /// What staff counted. Null while PENDING.
  final num? receivedAmountPaise;
  final DateTime? receivedAt;

  /// Staff member who counted it. Admin view only.
  final StaffRefDto? receivedBy;

  /// Staff note on receiving or disputing it.
  final String? note;
  final DateTime createdAt;

  /// The cash payments it covers, oldest first.
  final List<CashCollectionDto> collections;

  Map<String, Object?> toJson() => _$CashHandoverDtoToJson(this);
}
