// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'client_app.dart';
import 'delivery_recipient_dto.dart';
import 'push_delivery_status.dart';

part 'delivery_dto.g.dart';

@JsonSerializable()
class DeliveryDto {
  const DeliveryDto({
    required this.id,
    required this.status,
    required this.app,
    required this.type,
    required this.title,
    required this.deviceCount,
    required this.failedCount,
    required this.errorCode,
    required this.reason,
    required this.recipient,
    required this.orderId,
    required this.orderNumber,
    required this.createdAt,
    required this.handledAt,
    required this.handledByName,
    required this.canRetry,
    required this.retryBlockedReason,
  });

  factory DeliveryDto.fromJson(Map<String, Object?> json) =>
      _$DeliveryDtoFromJson(json);

  final String id;
  final PushDeliveryStatus status;
  final ClientApp app;

  /// Kind of alert, e.g. order_status, payment_received
  final String type;

  /// Heading of the alert that was sent
  final String title;

  /// Phones the person has registered for this app
  final num deviceCount;

  /// How many of those phones refused it
  final num failedCount;

  /// Firebase error code of the first failure
  final String? errorCode;

  /// Why it did not arrive, in plain words
  final String reason;
  final DeliveryRecipientDto recipient;
  final String? orderId;
  final String? orderNumber;
  final DateTime createdAt;
  final DateTime? handledAt;
  final String? handledByName;

  /// False once it arrived, was already retried, or the notification is gone
  final bool canRetry;

  /// Why Retry is not offered, in plain words
  final String? retryBlockedReason;

  Map<String, Object?> toJson() => _$DeliveryDtoToJson(this);
}
