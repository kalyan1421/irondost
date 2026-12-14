// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'customer_due_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CustomerDueDto _$CustomerDueDtoFromJson(Map<String, dynamic> json) =>
    CustomerDueDto(
      orderId: json['orderId'] as String,
      orderNumber: json['orderNumber'] as String,
      duePaise: json['duePaise'] as num,
      deliveredAt: DateTime.parse(json['deliveredAt'] as String),
      waived: json['waived'] as bool,
    );

Map<String, dynamic> _$CustomerDueDtoToJson(CustomerDueDto instance) =>
    <String, dynamic>{
      'orderId': instance.orderId,
      'orderNumber': instance.orderNumber,
      'duePaise': instance.duePaise,
      'deliveredAt': instance.deliveredAt.toIso8601String(),
      'waived': instance.waived,
    };
