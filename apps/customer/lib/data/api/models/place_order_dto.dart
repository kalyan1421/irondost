// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'order_line_input.dart';
import 'payment_method.dart';
import 'time_slot.dart';

part 'place_order_dto.g.dart';

@JsonSerializable()
class PlaceOrderDto {
  const PlaceOrderDto({
    required this.items,
    required this.pickupDate,
    required this.pickupSlot,
    required this.deliveryDate,
    required this.deliverySlot,
    required this.pickupAddressId,
    required this.paymentMethod,
    this.express = false,
    this.promoCode,
    this.referralCode,
    this.deliveryAddressId,
    this.holdUntilPaid,
    this.instructions,
    this.careNote,
    this.carePhotoUrls,
  });
  
  factory PlaceOrderDto.fromJson(Map<String, Object?> json) => _$PlaceOrderDtoFromJson(json);
  
  final List<OrderLineInput> items;
  final String? promoCode;

  /// A friend's referral code (from an irondost.in/r/<code> link). Gives ₹50 off the customer's first order. An unusable code never blocks the order: it is dropped and reported in referralError. A typed promoCode replaces the referral discount, but the referral is still recorded.
  final String? referralCode;

  /// Express (next-day) order: delivered config.expressTurnaroundHours after pickup, with an Express charge of config.expressSurchargePercent of the items subtotal (before any coupon), at least config.expressMinFeePaise. Only when Express is switched on and every category in the basket allows it; otherwise 400 EXPRESS_NOT_AVAILABLE.
  final bool express;

  /// IST calendar date
  final String pickupDate;
  final TimeSlot pickupSlot;
  final String deliveryDate;
  final TimeSlot deliverySlot;
  final String pickupAddressId;

  /// Defaults to the pickup address
  final String? deliveryAddressId;
  final PaymentMethod paymentMethod;

  /// With paymentMethod ONLINE: the order is not placed until the payment is captured (or the customer switches to pay after delivery). Until then it is hidden from staff and lists and nobody is notified (awaitingPayment true); POST /orders/{id}/abandon-payment drops it, and one left unpaid is dropped after a while. Older apps leave it out.
  final bool? holdUntilPaid;
  final String? instructions;

  /// What the workshop should know about the clothes (stains, delicate fabric). Separate from instructions, which are for the pickup partner.
  final String? careNote;

  /// Photos of the clothes: URLs returned by POST /v1/me/uploads/care-photos for this customer, each used once and not yet on an order.
  final List<String>? carePhotoUrls;

  Map<String, Object?> toJson() => _$PlaceOrderDtoToJson(this);
}
