import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import 'notification_log_models.dart';

/// Repository for `/v1/admin/notification-deliveries`, using only the generated client.
class NotificationLogRepository {
  const NotificationLogRepository(this._api);

  final IronDostAdminApi _api;

  Future<DeliveryPageDto> fetchDeliveries({
    required NotificationLogFilter filter,
    required String todayIso,
    int page = 1,
    int pageSize = notificationLogPageSize,
  }) {
    return _api.openapi.notificationDeliveriesControllerList(
      status: filter.status,
      app: filter.app,
      followUp: filter.followUp,
      from: filter.fromDate(todayIso),
      orderNumber: filter.orderNumber.isEmpty ? null : filter.orderNumber,
      page: page,
      pageSize: pageSize,
    );
  }

  Future<DeliveryDto> retryDelivery(String id) {
    return _api.openapi.notificationDeliveriesControllerRetry(id: id);
  }

  Future<DeliveryDto> markHandled(String id) {
    return _api.openapi.notificationDeliveriesControllerHandled(id: id);
  }
}

final notificationLogRepositoryProvider = Provider<NotificationLogRepository>((
  ref,
) {
  return NotificationLogRepository(ref.watch(adminApiProvider));
});
