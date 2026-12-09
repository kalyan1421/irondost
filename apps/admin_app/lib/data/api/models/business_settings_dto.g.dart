// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'business_settings_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BusinessSettingsDto _$BusinessSettingsDtoFromJson(Map<String, dynamic> json) =>
    BusinessSettingsDto(
      adjustmentExpiryHours: json['adjustmentExpiryHours'] as num,
      issueFirstResponseHours: json['issueFirstResponseHours'] as num?,
      minOrderPaise: json['minOrderPaise'] as num,
      deliveryFeePaise: json['deliveryFeePaise'] as num,
      freeDeliveryAbovePaise: json['freeDeliveryAbovePaise'] as num?,
      minTurnaroundHours: json['minTurnaroundHours'] as num,
      bookingCutoffMinutes: json['bookingCutoffMinutes'] as num,
      maxAdvanceDays: json['maxAdvanceDays'] as num,
      dispatchLeadMinutes: json['dispatchLeadMinutes'] as num,
      dispatchBatchSize: json['dispatchBatchSize'] as num,
      offerTimeoutSeconds: json['offerTimeoutSeconds'] as num,
      dispatchRetryMinutes: json['dispatchRetryMinutes'] as num,
      driverMaxActiveLegs: json['driverMaxActiveLegs'] as num,
      driverLocationMaxAgeMinutes: json['driverLocationMaxAgeMinutes'] as num,
      supportPhone: json['supportPhone'] as String?,
      supportEmail: json['supportEmail'] as String?,
      serviceCenterLatitude: json['serviceCenterLatitude'] as num?,
      serviceCenterLongitude: json['serviceCenterLongitude'] as num?,
      serviceRadiusKm: json['serviceRadiusKm'] as num?,
      servicePincodes: (json['servicePincodes'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      pickupCapacityPerSlot: json['pickupCapacityPerSlot'] as num?,
      expressEnabled: json['expressEnabled'] as bool,
      expressTurnaroundHours: json['expressTurnaroundHours'] as num,
      expressSurchargePercent: json['expressSurchargePercent'] as num,
      expressMinFeePaise: json['expressMinFeePaise'] as num,
      cashSoftCapPaise: json['cashSoftCapPaise'] as num,
      dispatchMode: DispatchMode.fromJson(json['dispatchMode'] as String),
      singlePartnerId: json['singlePartnerId'] as String?,
      orderEmailEnabled: json['orderEmailEnabled'] as bool,
      orderEmailRecipients: (json['orderEmailRecipients'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      orderEmailSubject: json['orderEmailSubject'] as String,
      orderEmailConfigured: json['orderEmailConfigured'] as bool,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$BusinessSettingsDtoToJson(
  BusinessSettingsDto instance,
) => <String, dynamic>{
  'adjustmentExpiryHours': instance.adjustmentExpiryHours,
  'issueFirstResponseHours': ?instance.issueFirstResponseHours,
  'minOrderPaise': instance.minOrderPaise,
  'deliveryFeePaise': instance.deliveryFeePaise,
  'freeDeliveryAbovePaise': ?instance.freeDeliveryAbovePaise,
  'minTurnaroundHours': instance.minTurnaroundHours,
  'bookingCutoffMinutes': instance.bookingCutoffMinutes,
  'maxAdvanceDays': instance.maxAdvanceDays,
  'dispatchLeadMinutes': instance.dispatchLeadMinutes,
  'dispatchBatchSize': instance.dispatchBatchSize,
  'offerTimeoutSeconds': instance.offerTimeoutSeconds,
  'dispatchRetryMinutes': instance.dispatchRetryMinutes,
  'driverMaxActiveLegs': instance.driverMaxActiveLegs,
  'driverLocationMaxAgeMinutes': instance.driverLocationMaxAgeMinutes,
  'supportPhone': ?instance.supportPhone,
  'supportEmail': ?instance.supportEmail,
  'serviceCenterLatitude': ?instance.serviceCenterLatitude,
  'serviceCenterLongitude': ?instance.serviceCenterLongitude,
  'serviceRadiusKm': ?instance.serviceRadiusKm,
  'servicePincodes': instance.servicePincodes,
  'pickupCapacityPerSlot': ?instance.pickupCapacityPerSlot,
  'expressEnabled': instance.expressEnabled,
  'expressTurnaroundHours': instance.expressTurnaroundHours,
  'expressSurchargePercent': instance.expressSurchargePercent,
  'expressMinFeePaise': instance.expressMinFeePaise,
  'cashSoftCapPaise': instance.cashSoftCapPaise,
  'dispatchMode': instance.dispatchMode,
  'singlePartnerId': ?instance.singlePartnerId,
  'orderEmailEnabled': instance.orderEmailEnabled,
  'orderEmailRecipients': instance.orderEmailRecipients,
  'orderEmailSubject': instance.orderEmailSubject,
  'orderEmailConfigured': instance.orderEmailConfigured,
  'updatedAt': instance.updatedAt.toIso8601String(),
};
