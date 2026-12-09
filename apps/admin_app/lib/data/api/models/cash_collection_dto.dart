// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'cash_collection_dto.g.dart';

@JsonSerializable()
class CashCollectionDto {
  const CashCollectionDto({
    required this.paymentId,
    required this.orderId,
    required this.orderNumber,
    required this.amountPaise,
    required this.collectedAt,
  });

  factory CashCollectionDto.fromJson(Map<String, Object?> json) =>
      _$CashCollectionDtoFromJson(json);

  final String paymentId;
  final String orderId;
  final String orderNumber;
  final num amountPaise;

  /// When the partner recorded it (marked delivered with cash).
  final DateTime collectedAt;

  Map<String, Object?> toJson() => _$CashCollectionDtoToJson(this);
}
