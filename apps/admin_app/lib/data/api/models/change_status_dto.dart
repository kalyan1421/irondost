// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'collected_upi_dto.dart';
import 'order_status.dart';

part 'change_status_dto.g.dart';

@JsonSerializable()
class ChangeStatusDto {
  const ChangeStatusDto({
    required this.status,
    this.note,
    this.collectedCash,
    this.collectedUpi,
    this.keepTravelCharge,
    this.code,
    this.reason,
    this.photoKeys,
  });

  factory ChangeStatusDto.fromJson(Map<String, Object?> json) =>
      _$ChangeStatusDtoFromJson(json);

  final OrderStatus status;
  final String? note;

  /// With status DELIVERED: the partner or staff collected the balance in cash, so record it with the delivery.
  final bool? collectedCash;

  /// With status DELIVERED: staff received the balance by UPI at the door, so record it as captured with the delivery. Cannot be combined with collectedCash.
  final CollectedUpiDto? collectedUpi;

  /// With status CANCELLED: the partner had already travelled, so keep the travel charge. It is not refunded and the refund due is reduced by it. Without it, everything paid is refunded, the charge included.
  final bool? keepTravelCharge;

  /// With status DELIVERED: the customer's 4-digit delivery code. Without it, `reason` is required.
  final String? code;

  /// With status DELIVERED and no code: why the order is delivered without the code (kept on the order and in the audit log).
  final String? reason;

  /// With status DELIVERED: 0 to 3 handover photo keys from POST /v1/admin/uploads/delivery-photos, uploaded by this staff member in the last 12 hours and not on another order.
  final List<String>? photoKeys;

  Map<String, Object?> toJson() => _$ChangeStatusDtoToJson(this);
}
