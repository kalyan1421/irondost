// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'daily_orders.dart';

part 'dashboard_dto.g.dart';

@JsonSerializable()
class DashboardDto {
  const DashboardDto({
    required this.openIssues,
    required this.overdueIssues,
    required this.pendingAdjustments,
    required this.undeliveredAlerts,
    required this.byStatus,
    required this.pickupsToday,
    required this.deliveriesToday,
    required this.ordersToday,
    required this.needsAttention,
    required this.refundsDue,
    required this.driversOnline,
    required this.collectedTodayPaise,
    required this.collectedLast7DaysPaise,
    required this.collectedLast30DaysPaise,
    required this.dailyOrders,
  });

  factory DashboardDto.fromJson(Map<String, Object?> json) =>
      _$DashboardDtoFromJson(json);

  final num openIssues;
  final num overdueIssues;
  final num pendingAdjustments;

  /// Alerts from the last 14 days that did not reach the person and nobody has followed up
  final num undeliveredAlerts;

  /// Count of orders per status
  final Map<String, num> byStatus;
  final num pickupsToday;
  final num deliveriesToday;
  final num ordersToday;
  final num needsAttention;

  /// Orders where the customer is owed money back (cancelled after paying, or overpaid)
  final num refundsDue;
  final num driversOnline;
  final num collectedTodayPaise;
  final num collectedLast7DaysPaise;
  final num collectedLast30DaysPaise;
  final List<DailyOrders> dailyOrders;

  Map<String, Object?> toJson() => _$DashboardDtoToJson(this);
}
