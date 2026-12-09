// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delivery_recipient_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DeliveryRecipientDto _$DeliveryRecipientDtoFromJson(
  Map<String, dynamic> json,
) => DeliveryRecipientDto(
  id: json['id'] as String,
  name: json['name'] as String?,
  phone: json['phone'] as String?,
);

Map<String, dynamic> _$DeliveryRecipientDtoToJson(
  DeliveryRecipientDto instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': ?instance.name,
  'phone': ?instance.phone,
};
