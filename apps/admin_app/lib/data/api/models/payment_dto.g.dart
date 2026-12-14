// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PaymentDto _$PaymentDtoFromJson(Map<String, dynamic> json) => PaymentDto(
  id: json['id'] as String,
  provider: PaymentProvider.fromJson(json['provider'] as String),
  status: PaymentRecordStatus.fromJson(json['status'] as String),
  amountPaise: json['amountPaise'] as num,
  createdAt: DateTime.parse(json['createdAt'] as String),
  razorpayPaymentId: json['razorpayPaymentId'] as String?,
  reference: json['reference'] as String?,
  rejectedReason: json['rejectedReason'] as String?,
);

Map<String, dynamic> _$PaymentDtoToJson(PaymentDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'provider': instance.provider,
      'status': instance.status,
      'amountPaise': instance.amountPaise,
      'razorpayPaymentId': ?instance.razorpayPaymentId,
      'reference': ?instance.reference,
      'rejectedReason': ?instance.rejectedReason,
      'createdAt': instance.createdAt.toIso8601String(),
    };
