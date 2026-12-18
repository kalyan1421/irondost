// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/cancel_order_dto.dart';
import '../models/live_activity_token_dto.dart';
import '../models/order_dto.dart';
import '../models/order_page_dto.dart';
import '../models/order_rating_dto.dart';
import '../models/place_order_dto.dart';
import '../models/quote_dto.dart';
import '../models/quote_request_dto.dart';
import '../models/rate_order_dto.dart';
import '../models/reschedule_order_dto.dart';
import '../models/scope.dart';
import '../models/slot_option_dto.dart';
import '../models/time_slot.dart';

part 'orders_client.g.dart';

@RestApi()
abstract class OrdersClient {
  factory OrdersClient(Dio dio, {String? baseUrl}) = _OrdersClient;

  /// Server-side price for a basket, including promo validation. Call before placing. 409 DUES_OUTSTANDING while a delivered order is unpaid.
  @POST('/v1/orders/quote')
  Future<QuoteDto> ordersControllerQuote({
    @Body() required QuoteRequestDto body,
  });

  /// [idempotencyKey] - One value per checkout attempt (a UUID). Retrying with the same key returns the order the first attempt placed, with the Idempotent-Replayed: true header, instead of placing another.
  @POST('/v1/orders')
  Future<OrderDto> ordersControllerPlace({
    @Body() required PlaceOrderDto body,
    @Header('Idempotency-Key') String? idempotencyKey,
  });

  /// [scope] - active = not yet delivered or cancelled; past = delivered or cancelled; omit for all
  @GET('/v1/orders')
  Future<OrderPageDto> ordersControllerList({
    @Query('scope') Scope? scope,
    @Query('page') num? page = 1,
    @Query('pageSize') num? pageSize = 20,
  });

  @GET('/v1/orders/{id}')
  Future<OrderDto> ordersControllerGet({
    @Path('id') required String id,
  });

  /// Delivery windows for moving this order: they follow the given (new) pickup by the order's own turnaround (the slowest.
  /// service in it), not the basket-free default. Use when rescheduling.
  ///
  /// [pickupDate] - The (new) pickup date the delivery must follow.
  @GET('/v1/orders/{id}/delivery-slots')
  Future<List<SlotOptionDto>> ordersControllerDeliverySlots({
    @Path('id') required String id,
    @Query('pickupDate') required String pickupDate,
    @Query('pickupSlot') required TimeSlot pickupSlot,
    @Query('days') num? days = 7,
  });

  @POST('/v1/orders/{id}/adjustments/{adjustmentId}/approve')
  Future<OrderDto> ordersControllerApprove({
    @Path('id') required String id,
    @Path('adjustmentId') required String adjustmentId,
  });

  @POST('/v1/orders/{id}/adjustments/{adjustmentId}/decline')
  Future<OrderDto> ordersControllerDecline({
    @Path('id') required String id,
    @Path('adjustmentId') required String adjustmentId,
  });

  /// For an online order that has not been paid (a failed or abandoned payment): the partner collects the amount at delivery.
  @POST('/v1/orders/{id}/pay-on-delivery')
  Future<OrderDto> ordersControllerPayOnDelivery({
    @Path('id') required String id,
  });

  /// Moves the pickup and delivery time. Allowed until the clothes are picked up, twice per order. Prices do not change.
  /// When a partner had accepted the pickup, they are released and the order is offered again for the new time.
  ///
  /// [idempotencyKey] - One value per change (a UUID). Retrying the same change with the same key returns the order as it is now, with the Idempotent-Replayed: true header, and does not use up another reschedule.
  @POST('/v1/orders/{id}/reschedule')
  Future<OrderDto> ordersControllerReschedule({
    @Path('id') required String id,
    @Body() required RescheduleOrderDto body,
    @Header('Idempotency-Key') String? idempotencyKey,
  });

  /// The customer left the payment of an order that is not placed yet (holdUntilPaid) and went back to the basket: the order.
  /// is dropped quietly. 409 ORDER_PLACED once it is paid or switched to pay after delivery.
  @POST('/v1/orders/{id}/abandon-payment')
  Future<void> ordersControllerAbandonPayment({
    @Path('id') required String id,
  });

  /// Allowed until the clothes are picked up.
  @POST('/v1/orders/{id}/cancel')
  Future<OrderDto> ordersControllerCancel({
    @Path('id') required String id,
    @Body() required CancelOrderDto body,
  });

  /// The iPhone app started a Live Activity for this order (lock screen progress): status changes will update it until.
  /// the order is delivered or cancelled. Calling again with a new token replaces the old one. 409 ORDER_FINISHED once.
  /// the order has ended; 404 when the order or the phone is not the caller's.
  @PUT('/v1/orders/{id}/live-activity')
  Future<void> liveActivitiesControllerRegister({
    @Path('id') required String id,
    @Body() required LiveActivityTokenDto body,
  });

  /// Rates a delivered order 1–5 stars, or changes the rating, for 14 days after delivery. NOT_FOUND for someone else's.
  /// order; ORDER_NOT_DELIVERED (409) before delivery; RATING_CLOSED (409) after the window.
  @PUT('/v1/orders/{id}/rating')
  Future<OrderRatingDto> orderRatingControllerRate({
    @Path('id') required String id,
    @Body() required RateOrderDto body,
  });
}
