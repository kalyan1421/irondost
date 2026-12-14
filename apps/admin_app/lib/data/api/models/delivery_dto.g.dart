// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delivery_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DeliveryDto _$DeliveryDtoFromJson(Map<String, dynamic> json) => DeliveryDto(
  id: json['id'] as String,
  status: PushDeliveryStatus.fromJson(json['status'] as String),
  app: ClientApp.fromJson(json['app'] as String),
  type: json['type'] as String,
  title: json['title'] as String,
  deviceCount: json['deviceCount'] as num,
  failedCount: json['failedCount'] as num,
  errorCode: json['errorCode'] as String?,
  reason: json['reason'] as String,
  recipient: DeliveryRecipientDto.fromJson(
    json['recipient'] as Map<String, dynamic>,
  ),
  orderId: json['orderId'] as String?,
  orderNumber: json['orderNumber'] as String?,
  createdAt: DateTime.parse(json['createdAt'] as String),
  handledAt: json['handledAt'] == null
      ? null
      : DateTime.parse(json['handledAt'] as String),
  handledByName: json['handledByName'] as String?,
  canRetry: json['canRetry'] as bool,
  retryBlockedReason: json['retryBlockedReason'] as String?,
);

Map<String, dynamic> _$DeliveryDtoToJson(DeliveryDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'status': instance.status,
      'app': instance.app,
      'type': instance.type,
      'title': instance.title,
      'deviceCount': instance.deviceCount,
      'failedCount': instance.failedCount,
      'errorCode': ?instance.errorCode,
      'reason': instance.reason,
      'recipient': instance.recipient,
      'orderId': ?instance.orderId,
      'orderNumber': ?instance.orderNumber,
      'createdAt': instance.createdAt.toIso8601String(),
      'handledAt': ?instance.handledAt?.toIso8601String(),
      'handledByName': ?instance.handledByName,
      'canRetry': instance.canRetry,
      'retryBlockedReason': ?instance.retryBlockedReason,
    };
