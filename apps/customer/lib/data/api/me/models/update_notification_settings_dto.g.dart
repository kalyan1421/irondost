// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_notification_settings_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UpdateNotificationSettingsDto _$UpdateNotificationSettingsDtoFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['offers'],
    disallowNullValues: const ['offers'],
  );
  return UpdateNotificationSettingsDto(
    offers: json['offers'] as bool,
    additionalProperties:
        UpdateNotificationSettingsDto._extras(json, 'additionalProperties') ==
            null
        ? const {}
        : UpdateNotificationSettingsDto._readExtras(
            UpdateNotificationSettingsDto._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$UpdateNotificationSettingsDtoToJson(
  UpdateNotificationSettingsDto instance,
) => <String, dynamic>{'offers': instance.offers};
