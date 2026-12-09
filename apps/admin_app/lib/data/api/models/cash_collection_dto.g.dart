// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cash_collection_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CashCollectionDto _$CashCollectionDtoFromJson(Map<String, dynamic> json) =>
    CashCollectionDto(
      paymentId: json['paymentId'] as String,
      orderId: json['orderId'] as String,
      orderNumber: json['orderNumber'] as String,
      amountPaise: json['amountPaise'] as num,
      collectedAt: DateTime.parse(json['collectedAt'] as String),
    );

Map<String, dynamic> _$CashCollectionDtoToJson(CashCollectionDto instance) =>
    <String, dynamic>{
      'paymentId': instance.paymentId,
      'orderId': instance.orderId,
      'orderNumber': instance.orderNumber,
      'amountPaise': instance.amountPaise,
      'collectedAt': instance.collectedAt.toIso8601String(),
    };
