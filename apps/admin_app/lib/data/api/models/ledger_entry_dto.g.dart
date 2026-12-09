// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ledger_entry_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LedgerEntryDto _$LedgerEntryDtoFromJson(Map<String, dynamic> json) =>
    LedgerEntryDto(
      id: json['id'] as String,
      kind: LedgerKind.fromJson(json['kind'] as String),
      status: LedgerStatus.fromJson(json['status'] as String),
      method: LedgerMethod.fromJson(json['method'] as String),
      amountPaise: json['amountPaise'] as num,
      orderId: json['orderId'] as String,
      orderNumber: json['orderNumber'] as String,
      customerId: json['customerId'] as String,
      customerName: json['customerName'] as String?,
      customerPhone: json['customerPhone'] as String?,
      reference: json['reference'] as String?,
      note: json['note'] as String?,
      failureReason: json['failureReason'] as String?,
      occurredAt: DateTime.parse(json['occurredAt'] as String),
    );

Map<String, dynamic> _$LedgerEntryDtoToJson(LedgerEntryDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'kind': instance.kind,
      'status': instance.status,
      'method': instance.method,
      'amountPaise': instance.amountPaise,
      'orderId': instance.orderId,
      'orderNumber': instance.orderNumber,
      'customerId': instance.customerId,
      'customerName': ?instance.customerName,
      'customerPhone': ?instance.customerPhone,
      'reference': ?instance.reference,
      'note': ?instance.note,
      'failureReason': ?instance.failureReason,
      'occurredAt': instance.occurredAt.toIso8601String(),
    };
