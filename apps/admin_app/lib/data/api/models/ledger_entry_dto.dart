// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'ledger_kind.dart';
import 'ledger_method.dart';
import 'ledger_status.dart';

part 'ledger_entry_dto.g.dart';

@JsonSerializable()
class LedgerEntryDto {
  const LedgerEntryDto({
    required this.id,
    required this.kind,
    required this.status,
    required this.method,
    required this.amountPaise,
    required this.orderId,
    required this.orderNumber,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.reference,
    required this.note,
    required this.failureReason,
    required this.occurredAt,
  });

  factory LedgerEntryDto.fromJson(Map<String, Object?> json) =>
      _$LedgerEntryDtoFromJson(json);

  /// Id of the payment or refund record
  final String id;
  final LedgerKind kind;
  final LedgerStatus status;

  /// Payment provider or refund method
  final LedgerMethod method;

  /// Always positive, in paise. `kind` says which way the money moved.
  final num amountPaise;
  final String orderId;
  final String orderNumber;
  final String customerId;

  /// Null once the customer has deleted their account
  final String? customerName;

  /// Sign-in number, else the contact number typed at checkout
  final String? customerPhone;

  /// Razorpay payment, order or refund id. Empty for cash and bank transfers.
  final String? reference;

  /// The note shown to the customer on a refund; who collected the cash on a cash payment
  final String? note;

  /// Why a refund failed, when known
  final String? failureReason;

  /// When the money moved: confirmed for a captured payment, processed for a refund that went through, otherwise when the record was created
  final DateTime occurredAt;

  Map<String, Object?> toJson() => _$LedgerEntryDtoToJson(this);
}
