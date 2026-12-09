// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'daily_orders.g.dart';

@JsonSerializable()
class DailyOrders {
  const DailyOrders({
    required this.date,
    required this.orders,
    required this.valuePaise,
  });

  factory DailyOrders.fromJson(Map<String, Object?> json) =>
      _$DailyOrdersFromJson(json);

  final String date;
  final num orders;
  final num valuePaise;

  Map<String, Object?> toJson() => _$DailyOrdersToJson(this);
}
