// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dashboard_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DashboardDto _$DashboardDtoFromJson(Map<String, dynamic> json) => DashboardDto(
  openIssues: json['openIssues'] as num,
  overdueIssues: json['overdueIssues'] as num,
  pendingAdjustments: json['pendingAdjustments'] as num,
  undeliveredAlerts: json['undeliveredAlerts'] as num,
  byStatus: Map<String, num>.from(json['byStatus'] as Map),
  pickupsToday: json['pickupsToday'] as num,
  deliveriesToday: json['deliveriesToday'] as num,
  ordersToday: json['ordersToday'] as num,
  needsAttention: json['needsAttention'] as num,
  refundsDue: json['refundsDue'] as num,
  driversOnline: json['driversOnline'] as num,
  collectedTodayPaise: json['collectedTodayPaise'] as num,
  collectedLast7DaysPaise: json['collectedLast7DaysPaise'] as num,
  collectedLast30DaysPaise: json['collectedLast30DaysPaise'] as num,
  dailyOrders: (json['dailyOrders'] as List<dynamic>)
      .map((e) => DailyOrders.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$DashboardDtoToJson(DashboardDto instance) =>
    <String, dynamic>{
      'openIssues': instance.openIssues,
      'overdueIssues': instance.overdueIssues,
      'pendingAdjustments': instance.pendingAdjustments,
      'undeliveredAlerts': instance.undeliveredAlerts,
      'byStatus': instance.byStatus,
      'pickupsToday': instance.pickupsToday,
      'deliveriesToday': instance.deliveriesToday,
      'ordersToday': instance.ordersToday,
      'needsAttention': instance.needsAttention,
      'refundsDue': instance.refundsDue,
      'driversOnline': instance.driversOnline,
      'collectedTodayPaise': instance.collectedTodayPaise,
      'collectedLast7DaysPaise': instance.collectedLast7DaysPaise,
      'collectedLast30DaysPaise': instance.collectedLast30DaysPaise,
      'dailyOrders': instance.dailyOrders,
    };
