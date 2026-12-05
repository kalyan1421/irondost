// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'customer_due_dto.g.dart';

@JsonSerializable()
class CustomerDueDto {
  const CustomerDueDto({
    required this.orderId,
    required this.orderNumber,
    required this.duePaise,
    required this.deliveredAt,
    required this.waived,
  });
  
  factory CustomerDueDto.fromJson(Map<String, Object?> json) => _$CustomerDueDtoFromJson(json);
  
  final String orderId;
  final String orderNumber;

  /// Money still due, in paise.
  final num duePaise;
  final DateTime deliveredAt;

  /// Always false here: waived orders are left out of the customer's list.
  final bool waived;

  Map<String, Object?> toJson() => _$CustomerDueDtoToJson(this);
}
