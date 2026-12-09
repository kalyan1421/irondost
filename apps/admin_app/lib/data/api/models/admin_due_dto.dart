// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'dues_customer_dto.dart';

part 'admin_due_dto.g.dart';

@JsonSerializable()
class AdminDueDto {
  const AdminDueDto({
    required this.orderId,
    required this.orderNumber,
    required this.customer,
    required this.duePaise,
    required this.deliveredAt,
    required this.daysOverdue,
    required this.remindedAt24,
    required this.remindedAt72,
    required this.waived,
    required this.pendingUpi,
    required this.pendingUpiPaymentId,
  });

  factory AdminDueDto.fromJson(Map<String, Object?> json) =>
      _$AdminDueDtoFromJson(json);

  final String orderId;
  final String orderNumber;
  final DuesCustomerDto customer;

  /// Money still due, in paise.
  final num duePaise;
  final DateTime deliveredAt;

  /// Whole days since delivery (0 on the day).
  final num daysOverdue;

  /// When the 24 h reminder went out.
  final DateTime? remindedAt24;

  /// When the 72 h reminder went out.
  final DateTime? remindedAt72;

  /// Staff waived it. Only listed with includeWaived=true, and never counted in totalDuePaise.
  final bool waived;

  /// A partner recorded a UPI payment to the shop QR that staff have not confirmed yet.
  final bool pendingUpi;

  /// The pending UPI payment to confirm or reject (POST /v1/admin/payments/:id/confirm-upi).
  final String? pendingUpiPaymentId;

  Map<String, Object?> toJson() => _$AdminDueDtoToJson(this);
}
