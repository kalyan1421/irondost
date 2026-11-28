// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_settings_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

NotificationSettingsDto _$NotificationSettingsDtoFromJson(
  Map<String, dynamic> json,
) => NotificationSettingsDto(
  offers: json['offers'] as bool,
  orderUpdates: json['orderUpdates'] as bool,
);

Map<String, dynamic> _$NotificationSettingsDtoToJson(
  NotificationSettingsDto instance,
) => <String, dynamic>{
  'offers': instance.offers,
  'orderUpdates': instance.orderUpdates,
};
