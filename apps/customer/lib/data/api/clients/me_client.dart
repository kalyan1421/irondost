// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/customer_dues_dto.dart';
import '../models/me_dto.dart';
import '../models/my_referral_dto.dart';
import '../models/notification_page_dto.dart';
import '../models/notification_settings_dto.dart';
import '../models/register_device_dto.dart';
import '../models/remove_device_dto.dart';
import '../models/update_me_dto.dart';
import '../models/update_notification_settings_dto.dart';

part 'me_client.g.dart';

@RestApi()
abstract class MeClient {
  factory MeClient(Dio dio, {String? baseUrl}) = _MeClient;

  @GET('/v1/me')
  Future<MeDto> usersControllerMe();

  @PATCH('/v1/me')
  Future<MeDto> usersControllerUpdate({
    @Body() required UpdateMeDto body,
  });

  @DELETE('/v1/me')
  Future<void> usersControllerDeleteAccount();

  /// Which pushes the customer gets.
  @GET('/v1/me/notification-settings')
  Future<NotificationSettingsDto> usersControllerNotificationSettings();

  /// Turns offers and news pushes on or off. Order updates are always sent.
  @PUT('/v1/me/notification-settings')
  Future<NotificationSettingsDto> usersControllerUpdateNotificationSettings({
    @Body() required UpdateNotificationSettingsDto body,
  });

  @POST('/v1/me/devices')
  Future<void> usersControllerRegisterDevice({
    @Body() required RegisterDeviceDto body,
  });

  /// Call on sign-out so the device stops receiving this user's pushes.
  @POST('/v1/me/devices/remove')
  Future<void> usersControllerRemoveDevice({
    @Body() required RemoveDeviceDto body,
  });

  /// Delivered orders the customer still owes money for, oldest first. While there is one, booking a new order is refused (409 DUES_OUTSTANDING).
  @GET('/v1/me/dues')
  Future<CustomerDuesDto> customerDuesControllerMine();

  /// The customer's invite code (created on first call), share link and text, and the reward codes earned so far.
  @GET('/v1/me/referral')
  Future<MyReferralDto> myReferralControllerMine();

  @GET('/v1/me/notifications')
  Future<NotificationPageDto> notificationsControllerList({
    @Query('page') num? page = 1,
    @Query('pageSize') num? pageSize = 20,
  });

  @POST('/v1/me/notifications/{id}/read')
  Future<void> notificationsControllerRead({
    @Path('id') required String id,
  });

  @POST('/v1/me/notifications/read-all')
  Future<void> notificationsControllerReadAll();
}
