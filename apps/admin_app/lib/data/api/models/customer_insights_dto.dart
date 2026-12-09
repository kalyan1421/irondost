// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'lapsed_counts_dto.dart';

part 'customer_insights_dto.g.dart';

@JsonSerializable()
class CustomerInsightsDto {
  const CustomerInsightsDto({
    required this.newCustomers,
    required this.activeCustomers,
    required this.repeatCustomers,
    required this.repeatRate,
    required this.medianDaysBetweenOrders,
    required this.lapsed,
  });

  factory CustomerInsightsDto.fromJson(Map<String, Object?> json) =>
      _$CustomerInsightsDtoFromJson(json);

  /// Customers who signed up in the range.
  final num newCustomers;

  /// Customers with an order in the range.
  final num activeCustomers;

  /// Of the active customers, those with 2 or more non-cancelled orders ever.
  final num repeatCustomers;

  /// repeatCustomers / activeCustomers, 0–1. Null when there were no active customers.
  final num? repeatRate;

  /// Median days between consecutive orders of the same customer (orders in the range). Null with too little data.
  final num? medianDaysBetweenOrders;

  /// As of today, regardless of the range.
  final LapsedCountsDto lapsed;

  Map<String, Object?> toJson() => _$CustomerInsightsDtoToJson(this);
}
