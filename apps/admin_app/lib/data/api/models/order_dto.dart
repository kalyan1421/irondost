// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'due_state.dart';
import 'order_address_dto.dart';
import 'order_adjustment_dto.dart';
import 'order_delivery_dto.dart';
import 'order_event_dto.dart';
import 'order_intake_dto.dart';
import 'order_item_dto.dart';
import 'order_payment_dto.dart';
import 'order_rating_dto.dart';
import 'order_source.dart';
import 'order_status.dart';
import 'payment_method.dart';
import 'payment_status.dart';
import 'person_ref_dto.dart';
import 'refund_dto.dart';
import 'time_slot.dart';

part 'order_dto.g.dart';

@JsonSerializable()
class OrderDto {
  const OrderDto({
    required this.expressFeePaise,
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.source,
    required this.pickupDate,
    required this.pickupSlot,
    required this.pickupSlotLabel,
    required this.deliveryDate,
    required this.deliverySlot,
    required this.deliverySlotLabel,
    required this.pickupAddress,
    required this.deliveryAddress,
    required this.instructions,
    required this.careNote,
    required this.carePhotoUrls,
    required this.items,
    required this.subtotalPaise,
    required this.discountPaise,
    required this.deliveryFeePaise,
    required this.isExpress,
    required this.totalPaise,
    required this.paidPaise,
    required this.refundedPaise,
    required this.travelChargeKept,
    required this.amountDuePaise,
    required this.awaitingPayment,
    required this.dueState,
    required this.pickedUpAt,
    required this.promoCode,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.customer,
    required this.pickupDriver,
    required this.deliveryDriver,
    required this.allowedNextStatuses,
    required this.dispatchFailedAt,
    required this.cancelReason,
    required this.deliveredAt,
    required this.cancelledAt,
    required this.rescheduleCount,
    required this.reschedulesRemaining,
    required this.canReschedule,
    required this.createdAt,
    required this.updatedAt,
    required this.deliveryCode,
    required this.canRate,
    required this.turnaroundHours,
    required this.intake,
    required this.rating,
    required this.referralCode,
    this.refunds,
    this.payments,
    this.areaOverrideReason,
    this.capacityOverrideReason,
    this.events,
    this.deliveredWithoutCodeReason,
    this.deliveryTooSoon,
    this.duesWaivedAt,
    this.refundablePaise,
    this.revision,
    this.delivery,
    this.adjustments,
    this.deliveryCodeLocked,
    this.duesWaivedReason,
  });
  
  factory OrderDto.fromJson(Map<String, Object?> json) => _$OrderDtoFromJson(json);
  
  final num? revision;
  final List<OrderAdjustmentDto>? adjustments;
  final String id;
  final String orderNumber;
  final OrderStatus status;
  final OrderSource source;
  final String pickupDate;
  final TimeSlot pickupSlot;
  final String pickupSlotLabel;
  final String deliveryDate;
  final TimeSlot deliverySlot;
  final String deliverySlotLabel;
  final OrderAddressDto pickupAddress;
  final OrderAddressDto deliveryAddress;
  final String? instructions;

  /// What the customer told the workshop about their clothes. Separate from instructions, which are for the pickup partner.
  final String? careNote;

  /// Photos that came with the care note, oldest first. Full-size URLs.
  final List<String> carePhotoUrls;
  final List<OrderItemDto> items;
  final num subtotalPaise;
  final num discountPaise;
  final num deliveryFeePaise;

  /// Express (next-day) order: due back turnaroundHours (the Express hours) after pickup.
  final bool isExpress;

  /// The Express charge, part of totalPaise (total = subtotal − discount + delivery fee + Express charge). 0 when not Express.
  /// Recomputed from the new subtotal when items change; an Express order stays Express even if a service that is not.
  /// Express-allowed is added after booking.
  final num expressFeePaise;
  final num totalPaise;
  final num paidPaise;

  /// Sum of PENDING and PROCESSED refunds.
  final num refundedPaise;

  /// What can still be refunded (paidPaise - refundedPaise, less the travel charge when it was kept). Admin view only.
  final num? refundablePaise;

  /// Staff cancelled after the partner had already travelled, so the travel charge (deliveryFeePaise) was kept, not refunded.
  final bool travelChargeKept;
  final num amountDuePaise;

  /// An online order that is not placed yet: it waits for its payment (see PlaceOrderDto.holdUntilPaid).
  final bool awaitingPayment;

  /// NONE: nothing to pay now. PAY_AT_DELIVERY: a pay-on-delivery order that is not delivered yet and has money due. DUE_AFTER_DELIVERY: delivered and still unpaid (and not waived); booking a new order is refused until it is paid.
  final DueState dueState;

  /// When staff waived the money still due on this delivered order. Admin view only.
  final DateTime? duesWaivedAt;

  /// Why staff waived it. Admin view only.
  final String? duesWaivedReason;
  final String? promoCode;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final PersonRefDto? customer;
  final PersonRefDto? pickupDriver;
  final PersonRefDto? deliveryDriver;

  /// Statuses the caller is allowed to move this order to.
  final List<OrderStatus> allowedNextStatuses;
  final DateTime? dispatchFailedAt;
  final String? cancelReason;
  final DateTime? pickedUpAt;
  final DateTime? deliveredAt;
  final DateTime? cancelledAt;

  /// How many times the customer has moved the pickup or delivery time.
  final num rescheduleCount;

  /// Moves the customer has left on this order.
  final num reschedulesRemaining;

  /// Customer view: the pickup time can be changed now (not yet picked up, and moves remain). Always false for staff and partners.
  final bool canReschedule;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<OrderEventDto>? events;

  /// Oldest first. Customer and admin views only.
  final List<RefundDto>? refunds;

  /// Captured transactions only; excludes raw provider payloads and staff identities.
  final List<OrderPaymentDto>? payments;

  /// Staff view only: why a phone order was placed for an address outside the service area. Null when it was inside.
  final String? areaOverrideReason;

  /// Staff view only: why a phone order was booked into a pickup window that was already full. Null when there was room.
  final String? capacityOverrideReason;

  /// The friend's referral code this (first) order was booked with.
  final String? referralCode;

  /// Hours from pickup to the earliest delivery, from the slowest service in the order (the Express hours on an Express.
  /// order). Null on orders booked before 2.2.
  final num? turnaroundHours;

  /// Admin view only: the booked delivery is now sooner than the turnaround allows (items were changed after booking).
  /// Staff should move it; nothing is moved automatically.
  final bool? deliveryTooSoon;

  /// The customer's rating. Null until rated. Customer and admin views (null for partners).
  final OrderRatingDto? rating;

  /// Customer view: the order can be rated or re-rated now (delivered within the last 14 days).
  final bool canRate;

  /// Pieces and photos recorded at pickup. Null until staff record them.
  final OrderIntakeDto? intake;

  /// The handover photos the delivery partner took. On a single order (not list rows) for the customer who owns it, staff.
  /// and the order's delivery partner; null when there are none (staff deliveries and orders delivered before photos).
  final OrderDeliveryDto? delivery;

  /// The customer's 4-digit delivery code, which the partner types in to mark the order delivered. Admin: always.
  /// Customer: only while the order is READY_FOR_DELIVERY, DELIVERY_ASSIGNED or OUT_FOR_DELIVERY (null otherwise).
  /// Partner: always null.
  final String? deliveryCode;

  /// Admin and partner views: 5 wrong codes were typed, so only staff can mark it delivered now (in admin).
  final bool? deliveryCodeLocked;

  /// Admin view only: why staff marked the order delivered without the code. Null otherwise.
  final String? deliveredWithoutCodeReason;

  Map<String, Object?> toJson() => _$OrderDtoToJson(this);
}
