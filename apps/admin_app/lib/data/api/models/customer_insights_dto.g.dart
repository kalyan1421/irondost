// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'customer_insights_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CustomerInsightsDto _$CustomerInsightsDtoFromJson(Map<String, dynamic> json) =>
    CustomerInsightsDto(
      newCustomers: json['newCustomers'] as num,
      activeCustomers: json['activeCustomers'] as num,
      repeatCustomers: json['repeatCustomers'] as num,
      repeatRate: json['repeatRate'] as num?,
      medianDaysBetweenOrders: json['medianDaysBetweenOrders'] as num?,
      lapsed: LapsedCountsDto.fromJson(json['lapsed'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$CustomerInsightsDtoToJson(
  CustomerInsightsDto instance,
) => <String, dynamic>{
  'newCustomers': instance.newCustomers,
  'activeCustomers': instance.activeCustomers,
  'repeatCustomers': instance.repeatCustomers,
  'repeatRate': ?instance.repeatRate,
  'medianDaysBetweenOrders': ?instance.medianDaysBetweenOrders,
  'lapsed': instance.lapsed,
};
