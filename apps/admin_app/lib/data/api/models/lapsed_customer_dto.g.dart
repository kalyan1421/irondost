// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lapsed_customer_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LapsedCustomerDto _$LapsedCustomerDtoFromJson(Map<String, dynamic> json) =>
    LapsedCustomerDto(
      id: json['id'] as String,
      name: json['name'] as String?,
      phone: json['phone'] as String?,
      orderCount: json['orderCount'] as num,
      lastOrderAt: DateTime.parse(json['lastOrderAt'] as String),
      lastOrderNumber: json['lastOrderNumber'] as String,
      lastOrderPincode: json['lastOrderPincode'] as String?,
    );

Map<String, dynamic> _$LapsedCustomerDtoToJson(LapsedCustomerDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': ?instance.name,
      'phone': ?instance.phone,
      'orderCount': instance.orderCount,
      'lastOrderAt': instance.lastOrderAt.toIso8601String(),
      'lastOrderNumber': instance.lastOrderNumber,
      'lastOrderPincode': ?instance.lastOrderPincode,
    };
