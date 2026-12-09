// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_due_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminDueDto _$AdminDueDtoFromJson(Map<String, dynamic> json) => AdminDueDto(
  orderId: json['orderId'] as String,
  orderNumber: json['orderNumber'] as String,
  customer: DuesCustomerDto.fromJson(json['customer'] as Map<String, dynamic>),
  duePaise: json['duePaise'] as num,
  deliveredAt: DateTime.parse(json['deliveredAt'] as String),
  daysOverdue: json['daysOverdue'] as num,
  remindedAt24: json['remindedAt24'] == null
      ? null
      : DateTime.parse(json['remindedAt24'] as String),
  remindedAt72: json['remindedAt72'] == null
      ? null
      : DateTime.parse(json['remindedAt72'] as String),
  waived: json['waived'] as bool,
  pendingUpi: json['pendingUpi'] as bool,
  pendingUpiPaymentId: json['pendingUpiPaymentId'] as String?,
);

Map<String, dynamic> _$AdminDueDtoToJson(AdminDueDto instance) =>
    <String, dynamic>{
      'orderId': instance.orderId,
      'orderNumber': instance.orderNumber,
      'customer': instance.customer,
      'duePaise': instance.duePaise,
      'deliveredAt': instance.deliveredAt.toIso8601String(),
      'daysOverdue': instance.daysOverdue,
      'remindedAt24': ?instance.remindedAt24?.toIso8601String(),
      'remindedAt72': ?instance.remindedAt72?.toIso8601String(),
      'waived': instance.waived,
      'pendingUpi': instance.pendingUpi,
      'pendingUpiPaymentId': ?instance.pendingUpiPaymentId,
    };
