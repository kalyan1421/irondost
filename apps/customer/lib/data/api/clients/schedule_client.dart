// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/slot_option_dto.dart';
import '../models/time_slot.dart';

part 'schedule_client.g.dart';

@RestApi()
abstract class ScheduleClient {
  factory ScheduleClient(Dio dio, {String? baseUrl}) = _ScheduleClient;

  @GET('/v1/schedule/pickup-slots')
  Future<List<SlotOptionDto>> schedulingControllerPickupSlots({
    @Query('days') num? days = 7,
  });

  /// [categoryIds] - Comma-separated catalogue category ids in the basket. Delivery follows the slowest one's turnaround; unknown ids are ignored. Without it, the business-wide minimum turnaround applies.
  ///
  /// [express] - Windows for an Express order: delivery follows the pickup by the Express hours (config.expressTurnaroundHours). Needs categoryIds, Express switched on and every category Express-allowed; otherwise 400 EXPRESS_NOT_AVAILABLE.
  @GET('/v1/schedule/delivery-slots')
  Future<List<SlotOptionDto>> schedulingControllerDeliverySlots({
    @Query('pickupDate') required String pickupDate,
    @Query('pickupSlot') required TimeSlot pickupSlot,
    @Query('categoryIds') String? categoryIds,
    @Query('days') num? days = 7,
    @Query('express') bool? express = false,
  });
}
