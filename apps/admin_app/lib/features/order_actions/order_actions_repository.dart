import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';

final orderActionsRepositoryProvider = Provider<OrderActionsRepository>((ref) {
  return OrderActionsRepository(api: ref.watch(adminApiProvider));
});

/// API operations for the Order Detail "More actions" menu.
class OrderActionsRepository {
  const OrderActionsRepository({required this._api});

  final IronDostAdminApi _api;

  Future<OrderDto> setStatus({
    required String orderId,
    required OrderStatus status,
  }) {
    return _api.openapi.adminOrdersControllerChangeStatus(
      id: orderId,
      body: ChangeStatusDto(status: status),
    );
  }

  Future<OrderDto> cancelOrder({
    required String orderId,
    required String reason,
    required bool keepTravelCharge,
  }) {
    return _api.openapi.adminOrdersControllerChangeStatus(
      id: orderId,
      body: ChangeStatusDto(
        status: OrderStatus.cancelled,
        note: reason.trim(),
        keepTravelCharge: keepTravelCharge ? true : null,
      ),
    );
  }

  Future<OrderDto> createRefund({
    required String orderId,
    required int amountPaise,
    required RefundMethod method,
    required String note,
  }) {
    return _api.openapi.adminRefundsControllerCreate(
      id: orderId,
      body: CreateRefundDto(
        amountPaise: amountPaise,
        method: method,
        note: note.trim(),
      ),
    );
  }

  Future<void> recordCash({
    required String orderId,
    required int amountPaise,
  }) {
    return _api.openapi.adminPaymentsControllerRecordCash(
      id: orderId,
      body: RecordCashDto(amountPaise: amountPaise),
    );
  }

  Future<PaymentDto> recordUpi({
    required String orderId,
    String? reference,
  }) {
    final trimmed = reference?.trim();
    return _api.openapi.adminPaymentsControllerRecordUpi(
      id: orderId,
      body: RecordAdminUpiDto(
        reference: (trimmed == null || trimmed.isEmpty) ? null : trimmed,
      ),
    );
  }

  Future<OrderDto> waiveDues({
    required String orderId,
    required String reason,
  }) {
    return _api.openapi.adminOrdersControllerWaiveDues(
      id: orderId,
      body: WaiveDuesDto(reason: reason.trim()),
    );
  }
}
