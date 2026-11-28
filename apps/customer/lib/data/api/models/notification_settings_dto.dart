// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'notification_settings_dto.g.dart';

@JsonSerializable()
class NotificationSettingsDto {
  const NotificationSettingsDto({
    required this.offers,
    required this.orderUpdates,
  });
  
  factory NotificationSettingsDto.fromJson(Map<String, Object?> json) => _$NotificationSettingsDtoFromJson(json);
  
  /// Offers and news (campaign pushes).
  final bool offers;

  /// Always true
  final bool orderUpdates;

  Map<String, Object?> toJson() => _$NotificationSettingsDtoToJson(this);
}
