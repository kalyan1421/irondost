// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_settings_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

NotificationSettingsDto _$NotificationSettingsDtoFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['offers', 'orderUpdates'],
    disallowNullValues: const ['offers', 'orderUpdates'],
  );
  return NotificationSettingsDto(
    offers: json['offers'] as bool,
    orderUpdates: json['orderUpdates'] as bool,
    additionalProperties:
        NotificationSettingsDto._extras(json, 'additionalProperties') == null
        ? const {}
        : NotificationSettingsDto._readExtras(
            NotificationSettingsDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$NotificationSettingsDtoToJson(
  NotificationSettingsDto instance,
) => <String, dynamic>{
  'offers': instance.offers,
  'orderUpdates': instance.orderUpdates,
};
