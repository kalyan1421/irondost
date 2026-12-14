import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import 'payments_models.dart';

final paymentsRepositoryProvider = Provider<PaymentsRepository>((ref) {
  return PaymentsRepository(api: ref.watch(adminApiProvider));
});

/// Data access for Payments ledger, Payment mix, and UPI confirm/reject.
class PaymentsRepository {
  const PaymentsRepository({required this.api});

  final IronDostAdminApi api;

  Future<LedgerPageDto> fetchLedgerPage({
    required PaymentsLedgerFilter filter,
    required int page,
    int pageSize = paymentsLedgerPageSize,
  }) {
    final trimmedSearch = filter.search.trim();
    final trimmedFrom = filter.from.trim();
    final trimmedTo = filter.to.trim();

    return api.openapi.ledgerControllerList(
      page: page,
      pageSize: pageSize,
      kind: filter.kind,
      status: filter.status,
      method: filter.method,
      from: trimmedFrom.isEmpty ? null : trimmedFrom,
      to: trimmedTo.isEmpty ? null : trimmedTo,
      search: trimmedSearch.isEmpty ? null : trimmedSearch,
    );
  }

  Future<PaymentMixDto> fetchPaymentMix({
    required String from,
    required String to,
  }) {
    return api.openapi.adminDuesControllerMix(from: from, to: to);
  }

  Future<List<PaymentDto>> listOrderPayments(String orderId) {
    return api.openapi.adminPaymentsControllerList(id: orderId);
  }

  Future<PaymentDto> confirmUpi(String paymentId) {
    return api.openapi.adminUpiPaymentsControllerConfirm(id: paymentId);
  }

  Future<PaymentDto> rejectUpi({
    required String paymentId,
    required String reason,
  }) {
    return api.openapi.adminUpiPaymentsControllerReject(
      id: paymentId,
      body: RejectUpiDto(reason: reason.trim()),
    );
  }
}
