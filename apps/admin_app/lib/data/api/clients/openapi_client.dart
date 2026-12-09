// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'dart:convert';
import 'dart:io';

import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/address_dto.dart';
import '../models/admin_dues_page_dto.dart';
import '../models/admin_login_dto.dart';
import '../models/admin_login_result_dto.dart';
import '../models/admin_place_order_dto.dart';
import '../models/admin_rating_page_dto.dart';
import '../models/admin_referral_dto.dart';
import '../models/admin_referral_page_dto.dart';
import '../models/app_version_dto.dart';
import '../models/area_interest_item_dto.dart';
import '../models/area_interest_overview_dto.dart';
import '../models/area_interest_status.dart';
import '../models/assign_dto.dart';
import '../models/audience_count_dto.dart';
import '../models/audit_page_dto.dart';
import '../models/banner_dto.dart';
import '../models/business_settings_dto.dart';
import '../models/campaign_audience_dto.dart';
import '../models/campaign_dto.dart';
import '../models/cash_handover_dto.dart';
import '../models/cash_handover_page_dto.dart';
import '../models/catalog_category_dto.dart';
import '../models/catalog_item_dto.dart';
import '../models/change_status_dto.dart';
import '../models/check_address_dto.dart';
import '../models/check_address_result_dto.dart';
import '../models/client_app.dart';
import '../models/create_address_dto.dart';
import '../models/create_banner_dto.dart';
import '../models/create_campaign_dto.dart';
import '../models/create_category_dto.dart';
import '../models/create_customer_dto.dart';
import '../models/create_driver_dto.dart';
import '../models/create_item_dto.dart';
import '../models/create_promotion_dto.dart';
import '../models/create_refund_dto.dart';
import '../models/create_staff_dto.dart';
import '../models/customer_detail_dto.dart';
import '../models/customer_page_dto.dart';
import '../models/dashboard_dto.dart';
import '../models/days.dart';
import '../models/delete_result_dto.dart';
import '../models/deliver_with_dues_dto.dart';
import '../models/delivery_dto.dart';
import '../models/delivery_follow_up.dart';
import '../models/delivery_page_dto.dart';
import '../models/device_platform.dart';
import '../models/driver_list_item_dto.dart';
import '../models/driver_summary_dto.dart';
import '../models/dues_summary_dto.dart';
import '../models/enum0.dart';
import '../models/image_upload_dto.dart';
import '../models/insights_dto.dart';
import '../models/intake_photo_upload_dto.dart';
import '../models/issue_dto.dart';
import '../models/issue_message_body_dto.dart';
import '../models/issue_page_dto.dart';
import '../models/issue_status.dart';
import '../models/item_edit_preview_dto.dart';
import '../models/lapsed_customer_page_dto.dart';
import '../models/ledger_kind.dart';
import '../models/ledger_method.dart';
import '../models/ledger_page_dto.dart';
import '../models/ledger_status_filter.dart';
import '../models/me_dto.dart';
import '../models/order_dto.dart';
import '../models/order_page_dto.dart';
import '../models/order_status.dart';
import '../models/overdue.dart';
import '../models/payment_dto.dart';
import '../models/payment_mix_dto.dart';
import '../models/promotion_dto.dart';
import '../models/public_config_dto.dart';
import '../models/push_delivery_status.dart';
import '../models/quote_dto.dart';
import '../models/quote_request_dto.dart';
import '../models/receive_cash_handover_dto.dart';
import '../models/record_admin_upi_dto.dart';
import '../models/record_cash_dto.dart';
import '../models/record_intake_dto.dart';
import '../models/referral_status.dart';
import '../models/register_device_dto.dart';
import '../models/reject_upi_dto.dart';
import '../models/remove_device_dto.dart';
import '../models/slot_option_dto.dart';
import '../models/start_session_dto.dart';
import '../models/status.dart';
import '../models/test_campaign_dto.dart';
import '../models/test_result_dto.dart';
import '../models/time_slot.dart';
import '../models/unassign_dto.dart';
import '../models/update_address_dto.dart';
import '../models/update_banner_dto.dart';
import '../models/update_category_dto.dart';
import '../models/update_customer_dto.dart';
import '../models/update_driver_dto.dart';
import '../models/update_issue_dto.dart';
import '../models/update_item_dto.dart';
import '../models/update_items_dto.dart';
import '../models/update_me_dto.dart';
import '../models/update_promotion_dto.dart';
import '../models/update_settings_dto.dart';
import '../models/update_staff_dto.dart';
import '../models/upsert_app_version_dto.dart';
import '../models/user_dto.dart';
import '../models/waive_dues_dto.dart';

part 'openapi_client.g.dart';

@RestApi()
abstract class OpenapiClient {
  factory OpenapiClient(Dio dio, {String? baseUrl}) = _OpenapiClient;

  /// Exchange a verified Firebase phone-OTP token for a user record.
  @POST('/v1/auth/session')
  Future<UserDto> authControllerSession({
    @Body() required StartSessionDto body,
  });

  /// Admin sign-in with email + password. Everyone else signs in with a phone code.
  @POST('/v1/auth/admin-login')
  Future<AdminLoginResultDto> authControllerAdminLogin({
    @Body() required AdminLoginDto body,
  });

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

  @GET('/v1/config')
  Future<PublicConfigDto> publicConfigControllerGet();

  /// Tests an address against the saved service area before customers meet the edge: type a map position, a PIN code, or both.
  @POST('/v1/admin/settings/check-address')
  Future<CheckAddressResultDto> checkAddressControllerCheck({
    @Body() required CheckAddressDto body,
  });

  @GET('/v1/me')
  Future<MeDto> usersControllerMe();

  @PATCH('/v1/me')
  Future<MeDto> usersControllerUpdate({
    @Body() required UpdateMeDto body,
  });

  @DELETE('/v1/me')
  Future<void> usersControllerDeleteAccount();

  @POST('/v1/me/devices')
  Future<void> usersControllerRegisterDevice({
    @Body() required RegisterDeviceDto body,
  });

  /// Call on sign-out so the device stops receiving this user's pushes.
  @POST('/v1/me/devices/remove')
  Future<void> usersControllerRemoveDevice({
    @Body() required RemoveDeviceDto body,
  });

  /// Upload an image (max 8 MB). It is cleaned, resized and stored as WebP; use the returned URL in imageUrl.
  ///
  /// [purpose] - Name not received and was auto-generated.
  @MultiPart()
  @POST('/v1/admin/uploads/images')
  Future<ImageUploadDto> uploadsControllerUploadImage({
    @Part(name: 'file') required File file,
    @Part(name: 'purpose') required Enum0 purpose,
  });

  /// A photo of the clothes at pickup (max 8 MB), cleaned and stored as WebP. Upload one at a time; attach up to 5 to an.
  /// order with PUT /v1/admin/orders/:id/intake. A photo that is never attached is not shown anywhere.
  @MultiPart()
  @POST('/v1/admin/uploads/intake-photos')
  Future<IntakePhotoUploadDto> intakeUploadsControllerUploadIntakePhoto({
    @Part(name: 'file') required File file,
  });

  /// A photo of the handover at the customer's door (max 8 MB), cleaned and stored as WebP under this staff member's.
  /// prefix; the same limits as partner delivery photos. Upload one at a time; send up to 3 keys as photoKeys with.
  /// POST /v1/admin/orders/:id/status (status DELIVERED), within 12 hours.
  @MultiPart()
  @POST('/v1/admin/uploads/delivery-photos')
  Future<IntakePhotoUploadDto> intakeUploadsControllerUploadDeliveryPhoto({
    @Part(name: 'file') required File file,
  });

  /// Who asked to be told when we reach them: counts by PIN code, locality and distance band, and the requests newest first.
  ///
  /// [status] - OPEN: not told yet. TOLD: staff told the customer. ALL: both.
  @GET('/v1/admin/area-interest')
  Future<AreaInterestOverviewDto> adminAreaInterestControllerOverview({
    @Query('status') AreaInterestStatus? status,
    @Query('page') num? page = 1,
    @Query('pageSize') num? pageSize = 20,
  });

  /// Staff have told this customer we now serve them.
  @POST('/v1/admin/area-interest/{id}/told')
  Future<AreaInterestItemDto> adminAreaInterestControllerTold({
    @Path('id') required String id,
  });

  @GET('/v1/admin/catalog')
  Future<List<CatalogCategoryDto>> adminCatalogControllerList();

  @POST('/v1/admin/catalog/categories')
  Future<CatalogCategoryDto> adminCatalogControllerCreateCategory({
    @Body() required CreateCategoryDto body,
  });

  @PATCH('/v1/admin/catalog/categories/{id}')
  Future<CatalogCategoryDto> adminCatalogControllerUpdateCategory({
    @Path('id') required String id,
    @Body() required UpdateCategoryDto body,
  });

  @DELETE('/v1/admin/catalog/categories/{id}')
  Future<void> adminCatalogControllerDeleteCategory({
    @Path('id') required String id,
  });

  @POST('/v1/admin/catalog/items')
  Future<CatalogItemDto> adminCatalogControllerCreateItem({
    @Body() required CreateItemDto body,
  });

  @PATCH('/v1/admin/catalog/items/{id}')
  Future<CatalogItemDto> adminCatalogControllerUpdateItem({
    @Path('id') required String id,
    @Body() required UpdateItemDto body,
  });

  /// Deletes the item, or deactivates it if past orders reference it.
  @DELETE('/v1/admin/catalog/items/{id}')
  Future<DeleteResultDto> adminCatalogControllerDeleteItem({
    @Path('id') required String id,
  });

  /// Promotions, newest first. Referrers' personal reward codes (one per delivered referral) are left out unless asked for,.
  /// so the list stays short; GET /v1/admin/referrals shows them with their referral.
  ///
  /// [includeRewards] - Include referrers’ personal reward codes (newest 500).
  @GET('/v1/admin/promotions')
  Future<List<PromotionDto>> adminPromotionsControllerList({
    @Query('includeRewards') bool? includeRewards = false,
  });

  @POST('/v1/admin/promotions')
  Future<PromotionDto> adminPromotionsControllerCreate({
    @Body() required CreatePromotionDto body,
  });

  @PATCH('/v1/admin/promotions/{id}')
  Future<PromotionDto> adminPromotionsControllerUpdate({
    @Path('id') required String id,
    @Body() required UpdatePromotionDto body,
  });

  /// Used promotions are deactivated instead of deleted.
  @DELETE('/v1/admin/promotions/{id}')
  Future<DeleteResultDto> adminPromotionsControllerRemove({
    @Path('id') required String id,
  });

  @GET('/v1/admin/banners')
  Future<List<BannerDto>> adminBannersControllerList();

  @POST('/v1/admin/banners')
  Future<BannerDto> adminBannersControllerCreate({
    @Body() required CreateBannerDto body,
  });

  @PATCH('/v1/admin/banners/{id}')
  Future<BannerDto> adminBannersControllerUpdate({
    @Path('id') required String id,
    @Body() required UpdateBannerDto body,
  });

  @DELETE('/v1/admin/banners/{id}')
  Future<void> adminBannersControllerRemove({
    @Path('id') required String id,
  });

  /// Apps call this on launch: below minVersion → force update; below latestVersion → suggest update.
  @GET('/v1/app-versions')
  Future<dynamic> appVersionsControllerGet({
    @Query('app') required ClientApp app,
    @Query('platform') required DevicePlatform platform,
  });

  @PUT('/v1/app-versions')
  Future<AppVersionDto> appVersionsControllerUpsert({
    @Body() required UpsertAppVersionDto body,
  });

  /// Delivered orders still unpaid, oldest first. Filter by days since delivery and customer name or phone.
  ///
  /// [minDaysOverdue] - Only orders delivered at least this many days ago.
  ///
  /// [customer] - Customer name or phone (part of it).
  ///
  /// [includeWaived] - Also list orders whose dues were waived (flagged waived: true, not counted in totalDuePaise).
  @GET('/v1/admin/dues')
  Future<AdminDuesPageDto> adminDuesControllerList({
    @Query('minDaysOverdue') num? minDaysOverdue,
    @Query('customer') String? customer,
    @Query('includeWaived') bool? includeWaived,
    @Query('page') num? page = 1,
    @Query('pageSize') num? pageSize = 20,
  });

  @GET('/v1/admin/dues/summary')
  Future<DuesSummaryDto> adminDuesControllerSummary();

  /// Money in by how it arrived (online before the partner came, UPI at the door, UPI to the shop, cash, waived) over IST days.
  ///
  /// [from] - First day (IST, YYYY-MM-DD). Default: 30 days before `to`.
  ///
  /// [to] - Last day (IST, YYYY-MM-DD, inclusive). Default: today.
  @GET('/v1/admin/payments/mix')
  Future<PaymentMixDto> adminDuesControllerMix({
    @Query('from') String? from,
    @Query('to') String? to,
  });

  /// [search] - Order number, customer phone or name.
  ///
  /// [pickupFrom] - Pickup date from (IST).
  ///
  /// [pickupTo] - Pickup date to (IST, inclusive).
  ///
  /// [dispatchFailed] - Only orders where automatic dispatch found no driver.
  ///
  /// [refundDue] - Only orders where the customer is owed money back (cancelled after paying, or overpaid).
  ///
  /// [express] - Only Express (next-day) orders.
  @GET('/v1/admin/orders')
  Future<OrderPageDto> adminOrdersControllerList({
    @Query('createdFrom') String? createdFrom,
    @Query('createdTo') String? createdTo,
    @Query('deliveryFrom') String? deliveryFrom,
    @Query('deliveryTo') String? deliveryTo,
    @Query('excludeCancelled') bool? excludeCancelled,
    @Query('approvalPending') bool? approvalPending,
    @Query('unpaid') bool? unpaid,
    @Query('overdue') Overdue? overdue,
    @Query('status') List<OrderStatus>? status,
    @Query('search') String? search,
    @Query('pickupFrom') String? pickupFrom,
    @Query('pickupTo') String? pickupTo,
    @Query('customerId') String? customerId,
    @Query('driverId') String? driverId,
    @Query('dispatchFailed') bool? dispatchFailed,
    @Query('refundDue') bool? refundDue,
    @Query('express') bool? express,
    @Query('page') num? page = 1,
    @Query('pageSize') num? pageSize = 20,
  });

  /// Place an order on a customer's behalf (phone orders).
  ///
  /// [idempotencyKey] - Reuse the same key when retrying one phone-order draft.
  @POST('/v1/admin/orders')
  Future<OrderDto> adminOrdersControllerPlace({
    @Body() required AdminPlaceOrderDto body,
    @Header('Idempotency-Key') String? idempotencyKey,
  });

  @GET('/v1/admin/orders/{id}')
  Future<OrderDto> adminOrdersControllerGet({
    @Path('id') required String id,
  });

  @POST('/v1/admin/orders/quote/{customerId}')
  Future<QuoteDto> adminOrdersControllerQuote({
    @Path('customerId') required String customerId,
    @Body() required QuoteRequestDto body,
  });

  /// Move an order along its lifecycle. Driver assignment uses the assign endpoint instead.
  @POST('/v1/admin/orders/{id}/status')
  Future<OrderDto> adminOrdersControllerChangeStatus({
    @Path('id') required String id,
    @Body() required ChangeStatusDto body,
  });

  /// Let go of the money still due on a delivered order (a reason is required). It is no longer in dues and stops blocking the.
  /// customer. 409 NOT_IN_DUES when the order is not delivered, owes nothing, or is already waived.
  @POST('/v1/admin/orders/{id}/dues/waive')
  Future<OrderDto> adminOrdersControllerWaiveDues({
    @Path('id') required String id,
    @Body() required WaiveDuesDto body,
  });

  /// Mark the order delivered while money is still due, with a reason: it then shows in dues. The delivery code rules are.
  /// those of any delivery by staff (the code, or `withoutCodeReason`). 409 NOTHING_DUE when nothing is due.
  @POST('/v1/admin/orders/{id}/deliver-with-dues')
  Future<OrderDto> adminOrdersControllerDeliverWithDues({
    @Path('id') required String id,
    @Body() required DeliverWithDuesDto body,
  });

  @PUT('/v1/admin/orders/{id}/items')
  Future<OrderDto> adminOrdersControllerUpdateItems({
    @Path('id') required String id,
    @Body() required UpdateItemsDto body,
  });

  /// Records what was counted at pickup: pieces, an optional note and up to 5 photos (keys from.
  /// POST /v1/admin/uploads/intake-photos). Allowed from PICKUP_ASSIGNED to PROCESSING; saving again replaces it.
  /// The customer is told the first time.
  @PUT('/v1/admin/orders/{id}/intake')
  Future<OrderDto> adminOrdersControllerRecordIntake({
    @Path('id') required String id,
    @Body() required RecordIntakeDto body,
  });

  @POST('/v1/admin/orders/{id}/items/quote')
  Future<ItemEditPreviewDto> adminOrdersControllerPreviewItems({
    @Path('id') required String id,
    @Body() required UpdateItemsDto body,
  });

  @GET('/v1/admin/orders/{id}/payments')
  Future<List<PaymentDto>> adminPaymentsControllerList({
    @Path('id') required String id,
  });

  @POST('/v1/admin/orders/{id}/payments/cash')
  Future<void> adminPaymentsControllerRecordCash({
    @Path('id') required String id,
    @Body() required RecordCashDto body,
  });

  /// Records a UPI payment received by staff outside the delivery flow, immediately captured for the full amount still due.
  /// (409 NOTHING_DUE when nothing is due).
  @POST('/v1/admin/orders/{id}/payments/upi')
  Future<PaymentDto> adminPaymentsControllerRecordUpi({
    @Path('id') required String id,
    @Body() required RecordAdminUpiDto body,
  });

  /// The money arrived in the shop's UPI: captures the payment, updates what the order has paid and sends the receipt. 409 ALREADY_DECIDED when done before.
  @POST('/v1/admin/payments/{id}/confirm-upi')
  Future<PaymentDto> adminUpiPaymentsControllerConfirm({
    @Path('id') required String id,
  });

  /// The money did not arrive: the pending payment is marked failed with the reason and the order stays in dues. 409 ALREADY_DECIDED when done before.
  @POST('/v1/admin/payments/{id}/reject-upi')
  Future<PaymentDto> adminUpiPaymentsControllerReject({
    @Path('id') required String id,
    @Body() required RejectUpiDto body,
  });

  /// Refund money on an order, with a note the customer sees. Works in any status.
  ///
  /// Errors: NOTHING_TO_REFUND, REFUND_EXCEEDS_PAID and REFUND_EXCEEDS_ONLINE_PAID (409, details.refundablePaise), NO_ONLINE_PAYMENT (409), REFUND_GATEWAY_ERROR (502, with Razorpay's message; nothing is saved).
  @POST('/v1/admin/orders/{id}/refunds')
  Future<OrderDto> adminRefundsControllerCreate({
    @Path('id') required String id,
    @Body() required CreateRefundDto body,
  });

  /// Referrals, newest first.
  @GET('/v1/admin/referrals')
  Future<AdminReferralPageDto> adminReferralsControllerList({
    @Query('status') ReferralStatus? status,
    @Query('page') num? page = 1,
    @Query('pageSize') num? pageSize = 20,
  });

  /// Cancels a referral: no reward is issued, and an unused reward code is switched off.
  @POST('/v1/admin/referrals/{id}/void')
  Future<AdminReferralDto> adminReferralsControllerVoid({
    @Path('id') required String id,
  });

  /// Partners' cash handovers, pending first then newest; filter by status, partner and business date.
  ///
  /// [status] - DECIDED = RECEIVED or DISPUTED. Default: all, pending first.
  ///
  /// [from] - First business date (IST, YYYY-MM-DD).
  ///
  /// [to] - Last business date (IST, YYYY-MM-DD).
  @GET('/v1/admin/cash-handovers')
  Future<CashHandoverPageDto> adminCashControllerList({
    @Query('status') Status? status,
    @Query('driverId') String? driverId,
    @Query('from') String? from,
    @Query('to') String? to,
    @Query('page') num? page = 1,
    @Query('pageSize') num? pageSize = 20,
  });

  /// The cash was counted. receivedAmountPaise equal to the handover marks it RECEIVED, any other amount DISPUTED (both.
  /// figures kept). The partner is told either way. 409 ALREADY_DECIDED when it was marked before.
  @POST('/v1/admin/cash-handovers/{id}/receive')
  Future<CashHandoverDto> adminCashControllerReceive({
    @Path('id') required String id,
    @Body() required ReceiveCashHandoverDto body,
  });

  @GET('/v1/admin/issues')
  Future<IssuePageDto> adminIssuesControllerList({
    @Query('status') IssueStatus? status,
    @Query('orderId') String? orderId,
    @Query('handledById') String? handledById,
    @Query('search') String? search,
    @Query('overdue') bool? overdue,
    @Query('page') num? page = 1,
    @Query('pageSize') num? pageSize = 20,
  });

  @GET('/v1/admin/issues/{id}')
  Future<IssueDto> adminIssuesControllerGet({
    @Path('id') required String id,
  });

  @PATCH('/v1/admin/issues/{id}')
  Future<IssueDto> adminIssuesControllerUpdate({
    @Path('id') required String id,
    @Body() required UpdateIssueDto body,
  });

  @POST('/v1/admin/issues/{id}/messages')
  Future<IssueDto> adminIssuesControllerMessage({
    @Path('id') required String id,
    @Body() required IssueMessageBodyDto body,
  });

  /// Payments and refunds as one list, newest first, with totals for everything the filters match.
  ///
  /// Each entry is one payment or one refund, with its order and customer. `status=problem` finds what needs attention: PENDING and FAILED entries. Dates are IST. Never includes gateway payloads.
  ///
  /// [status] - One status, or `problem` for PENDING or FAILED entries. CREATED (an online checkout that was started and not finished) is not a problem on its own.
  ///
  /// [method] - Payment provider or refund method.
  ///
  /// [from] - First day to include (IST).
  ///
  /// [to] - Last day to include (IST, inclusive).
  ///
  /// [search] - Order number, or the customer's phone (sign-in or contact number).
  @GET('/v1/admin/ledger')
  Future<LedgerPageDto> ledgerControllerList({
    @Query('page') num? page = 1,
    @Query('pageSize') num? pageSize = 20,
    @Query('kind') LedgerKind? kind,
    @Query('status') LedgerStatusFilter? status,
    @Query('method') LedgerMethod? method,
    @Query('from') String? from,
    @Query('to') String? to,
    @Query('search') String? search,
  });

  /// The same list as a CSV download.
  ///
  /// Takes the list's filters. At most 10,000 newest entries; when more matched, the X-Export-Truncated header is "true". Cells that start with =, +, - or @ are prefixed with an apostrophe.
  ///
  /// [status] - One status, or `problem` for PENDING or FAILED entries. CREATED (an online checkout that was started and not finished) is not a problem on its own.
  ///
  /// [method] - Payment provider or refund method.
  ///
  /// [from] - First day to include (IST).
  ///
  /// [to] - Last day to include (IST, inclusive).
  ///
  /// [search] - Order number, or the customer's phone (sign-in or contact number).
  @GET('/v1/admin/ledger/export')
  @DioResponseType(ResponseType.stream)
  Stream<String> ledgerControllerDownload({
    @Query('kind') LedgerKind? kind,
    @Query('status') LedgerStatusFilter? status,
    @Query('method') LedgerMethod? method,
    @Query('from') String? from,
    @Query('to') String? to,
    @Query('search') String? search,
  });

  @GET('/v1/admin/drivers')
  Future<List<DriverListItemDto>> adminDriversControllerList();

  @POST('/v1/admin/drivers')
  Future<UserDto> adminDriversControllerCreate({
    @Body() required CreateDriverDto body,
  });

  /// A partner's day (IST, default today): the same shape as GET /v1/driver/summary.
  ///
  /// [date] - IST calendar date (YYYY-MM-DD). Default: today in IST.
  @GET('/v1/admin/drivers/{id}/summary')
  Future<DriverSummaryDto> adminDriversControllerSummary({
    @Path('id') required String id,
    @Query('date') String? date,
  });

  @PATCH('/v1/admin/drivers/{id}')
  Future<UserDto> adminDriversControllerUpdate({
    @Path('id') required String id,
    @Body() required UpdateDriverDto body,
  });

  /// Assign (or reassign) a driver to the pickup or delivery leg of an order.
  @POST('/v1/admin/orders/{id}/assign')
  Future<OrderDto> adminDriversControllerAssign({
    @Path('id') required String id,
    @Body() required AssignDto body,
  });

  /// Remove the driver from a leg; automatic dispatch starts looking again.
  @POST('/v1/admin/orders/{id}/unassign')
  Future<OrderDto> adminDriversControllerUnassign({
    @Path('id') required String id,
    @Body() required UnassignDto body,
  });

  /// By default only alerts that did not fully arrive and nobody has followed up on, newest first.
  ///
  /// [status] - Only this outcome. Without it the list shows every alert that did not fully arrive (everything but SENT).
  ///
  /// [app] - Which app the alert was for.
  ///
  /// [from] - First day, YYYY-MM-DD (IST).
  ///
  /// [to] - Last day, YYYY-MM-DD (IST).
  ///
  /// [orderNumber] - Order number, or part of it.
  ///
  /// [followUp] - OPEN: nobody has followed up yet (the default). DONE: followed up or retried. ALL: both.
  @GET('/v1/admin/notification-deliveries')
  Future<DeliveryPageDto> notificationDeliveriesControllerList({
    @Query('status') PushDeliveryStatus? status,
    @Query('app') ClientApp? app,
    @Query('from') String? from,
    @Query('to') String? to,
    @Query('orderNumber') String? orderNumber,
    @Query('followUp') DeliveryFollowUp? followUp,
    @Query('page') num? page = 1,
    @Query('pageSize') num? pageSize = 20,
  });

  /// Sends the same alert once more. Recorded as a new delivery; refused if it already arrived.
  @POST('/v1/admin/notification-deliveries/{id}/retry')
  Future<DeliveryDto> notificationDeliveriesControllerRetry({
    @Path('id') required String id,
  });

  /// Marks the alert as followed up, so it leaves the open list and the dashboard count.
  @POST('/v1/admin/notification-deliveries/{id}/handled')
  Future<DeliveryDto> notificationDeliveriesControllerHandled({
    @Path('id') required String id,
  });

  /// The latest 100 campaigns, newest first, with how each one went.
  @GET('/v1/admin/campaigns')
  Future<List<CampaignDto>> adminCampaignsControllerList();

  /// Sends now, or at `scheduledAt` when it is in the future.
  @POST('/v1/admin/campaigns')
  Future<CampaignDto> adminCampaignsControllerCreate({
    @Body() required CreateCampaignDto body,
  });

  /// How many customers an audience matches, and how many of them can get a push.
  @POST('/v1/admin/campaigns/audience-count')
  Future<AudienceCountDto> adminCampaignsControllerAudienceCount({
    @Body() required CampaignAudienceDto body,
  });

  /// Sends the message to one customer's phone only.
  @POST('/v1/admin/campaigns/test')
  Future<TestResultDto> adminCampaignsControllerTest({
    @Body() required TestCampaignDto body,
  });

  /// Stops a scheduled campaign before it starts sending.
  @POST('/v1/admin/campaigns/{id}/cancel')
  Future<CampaignDto> adminCampaignsControllerCancel({
    @Path('id') required String id,
  });

  /// Ratings, newest first, with the average over the filtered set.
  ///
  /// [from] - Rated on or after (IST date).
  ///
  /// [to] - Rated on or before (IST date, inclusive).
  ///
  /// [maxStars] - Only ratings of this many stars or fewer, e.g. 3 for the low list.
  ///
  /// [driverId] - Only orders this partner picked up or delivered.
  @GET('/v1/admin/ratings')
  Future<AdminRatingPageDto> adminRatingsControllerList({
    @Query('from') String? from,
    @Query('to') String? to,
    @Query('maxStars') num? maxStars,
    @Query('driverId') String? driverId,
    @Query('page') num? page = 1,
    @Query('pageSize') num? pageSize = 20,
  });

  /// Repeat and lapsed customers, on-time rates, localities, sign-up funnel and ratings for an IST date range (≤ 180 days).
  ///
  /// [from] - IST date, inclusive.
  ///
  /// [to] - IST date, inclusive; at most 180 days after from.
  @GET('/v1/admin/insights')
  Future<InsightsDto> insightsControllerInsights({
    @Query('from') required String from,
    @Query('to') required String to,
  });

  /// Customers whose last order was at least `days` ago, longest ago first, with their phone to call.
  ///
  /// [days] - Last order at least this many days ago.
  @GET('/v1/admin/insights/lapsed')
  Future<LapsedCustomerPageDto> insightsControllerLapsed({
    @Query('days') required Days days,
    @Query('page') num? page = 1,
    @Query('pageSize') num? pageSize = 20,
  });

  @GET('/v1/admin/dashboard')
  Future<DashboardDto> adminControllerDashboard();

  /// Who changed what in the admin, newest first. Super admins only.
  ///
  /// [entity] - Only this kind of record, e.g. order, user, app_version.
  ///
  /// [entityId] - Only this record, e.g. an order id.
  @GET('/v1/admin/audit')
  Future<AuditPageDto> adminControllerAuditLog({
    @Query('actorId') String? actorId,
    @Query('action') String? action,
    @Query('from') String? from,
    @Query('to') String? to,
    @Query('entity') String? entity,
    @Query('entityId') String? entityId,
    @Query('page') num? page = 1,
    @Query('pageSize') num? pageSize = 20,
  });

  /// [search] - Name or phone
  @GET('/v1/admin/customers')
  Future<CustomerPageDto> adminControllerCustomers({
    @Query('search') String? search,
    @Query('page') num? page = 1,
    @Query('pageSize') num? pageSize = 20,
  });

  @POST('/v1/admin/customers')
  Future<UserDto> adminControllerCreateCustomer({
    @Body() required CreateCustomerDto body,
  });

  @GET('/v1/admin/customers/{id}')
  Future<CustomerDetailDto> adminControllerCustomer({
    @Path('id') required String id,
  });

  @PATCH('/v1/admin/customers/{id}')
  Future<UserDto> adminControllerUpdateCustomer({
    @Path('id') required String id,
    @Body() required UpdateCustomerDto body,
  });

  /// Deletes a customer's account on their request, for people who cannot open the app (the website's delete-account page.
  /// says to ask us). It does what the customer's own deletion does, including refusing while orders are in progress.
  @DELETE('/v1/admin/customers/{id}')
  Future<void> adminControllerDeleteCustomer({
    @Path('id') required String id,
  });

  @GET('/v1/admin/customers/{id}/addresses')
  Future<List<AddressDto>> adminControllerAddressesOf({
    @Path('id') required String id,
  });

  @POST('/v1/admin/customers/{id}/addresses')
  Future<AddressDto> adminControllerAddAddress({
    @Path('id') required String id,
    @Body() required CreateAddressDto body,
  });

  @PATCH('/v1/admin/customers/{id}/addresses/{addressId}')
  Future<AddressDto> adminControllerUpdateAddress({
    @Path('id') required String id,
    @Path('addressId') required String addressId,
    @Body() required UpdateAddressDto body,
  });

  @DELETE('/v1/admin/customers/{id}/addresses/{addressId}')
  Future<void> adminControllerRemoveAddress({
    @Path('id') required String id,
    @Path('addressId') required String addressId,
  });

  @GET('/v1/admin/settings')
  Future<BusinessSettingsDto> adminControllerGetSettings();

  @PATCH('/v1/admin/settings')
  Future<BusinessSettingsDto> adminControllerUpdateSettings({
    @Body() required UpdateSettingsDto body,
  });

  @GET('/v1/admin/staff')
  Future<List<UserDto>> adminStaffControllerList();

  @POST('/v1/admin/staff')
  Future<UserDto> adminStaffControllerCreate({
    @Body() required CreateStaffDto body,
  });

  @PATCH('/v1/admin/staff/{id}')
  Future<UserDto> adminStaffControllerUpdate({
    @Path('id') required String id,
    @Body() required UpdateStaffDto body,
  });
}
