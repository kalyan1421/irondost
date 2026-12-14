// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'daily_orders.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DailyOrders _$DailyOrdersFromJson(Map<String, dynamic> json) => DailyOrders(
  date: json['date'] as String,
  orders: json['orders'] as num,
  valuePaise: json['valuePaise'] as num,
);

Map<String, dynamic> _$DailyOrdersToJson(DailyOrders instance) =>
    <String, dynamic>{
      'date': instance.date,
      'orders': instance.orders,
      'valuePaise': instance.valuePaise,
    };
