import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/design/widgets/error_state.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

Map<String, Object?> _ledgerTotalsJson({
  int capturedCount = 2,
  int capturedPaise = 45000,
  int refundedCount = 1,
  int refundedPaise = 5000,
  int pendingCount = 1,
  int pendingPaise = 3000,
  int failedCount = 1,
  int failedPaise = 12000,
}) {
  return <String, Object?>{
    'captured': <String, Object?>{
      'count': capturedCount,
      'amountPaise': capturedPaise,
    },
    'refunded': <String, Object?>{
      'count': refundedCount,
      'amountPaise': refundedPaise,
    },
    'refundPending': <String, Object?>{
      'count': pendingCount,
      'amountPaise': pendingPaise,
    },
    'failed': <String, Object?>{
      'count': failedCount,
      'amountPaise': failedPaise,
    },
  };
}

Map<String, Object?> _ledgerEntryJson({
  String id = 'led-1',
  String kind = 'PAYMENT',
  String status = 'CAPTURED',
  String method = 'RAZORPAY',
  int amountPaise = 25000,
  String orderId = 'ord-101',
  String orderNumber = 'ID00101',
  String customerId = 'cust-101',
  String? customerName = 'Ananya Rao',
  String? customerPhone = '+919876501111',
  String? reference = 'pay_Rzp123',
  String? note,
  String? failureReason,
  String occurredAt = '2026-12-09T05:30:00.000Z',
}) {
  return <String, Object?>{
    'id': id,
    'kind': kind,
    'status': status,
    'method': method,
    'amountPaise': amountPaise,
    'orderId': orderId,
    'orderNumber': orderNumber,
    'customerId': customerId,
    'customerName': customerName,
    'customerPhone': customerPhone,
    'reference': reference,
    'note': note,
    'failureReason': failureReason,
    'occurredAt': occurredAt,
  };
}

Map<String, Object?> _ledgerPageJson({
  required List<Map<String, Object?>> items,
  int page = 1,
  int pageSize = 25,
  int? total,
  Map<String, Object?>? totals,
}) {
  return <String, Object?>{
    'items': items,
    'page': page,
    'pageSize': pageSize,
    'total': total ?? items.length,
    'totals': totals ?? _ledgerTotalsJson(),
  };
}

/// Widget tests for Payments ledger (`/more/payments`) and Payment mix (`/more/payments/mix`).
///
/// Uses only pre-G36 imports so it compiles and executes RED on the pre-G36 codebase.
void main() {
  final fixedUtc = DateTime.utc(2026, 12, 10, 6, 0); // 2026-12-10 11:30 IST

  group('Payments ledger and Payment mix screens', () {
    testWidgets(
      'displays totals and rows, sends query for each filter, and opens OrderDetailScreen on tap',
      (tester) async {
        useTallPhoneView(tester);
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final ledgerQueries = <Map<String, String>>[];

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/ledger' &&
              options.method == 'GET') {
            ledgerQueries.add(
              Map<String, String>.of(options.uri.queryParameters),
            );
            return FakeHttpClientAdapter.json(
              _ledgerPageJson(
                total: 5,
                items: <Map<String, Object?>>[
                  _ledgerEntryJson(
                    id: 'pay-1',
                    kind: 'PAYMENT',
                    status: 'CAPTURED',
                    method: 'RAZORPAY',
                    amountPaise: 25000,
                    orderId: 'ord-101',
                    orderNumber: 'ID00101',
                    customerName: 'Ananya Rao',
                    reference: 'pay_Rzp123',
                  ),
                  _ledgerEntryJson(
                    id: 'ref-1',
                    kind: 'REFUND',
                    status: 'FAILED',
                    method: 'BANK_TRANSFER',
                    amountPaise: 5000,
                    orderId: 'ord-102',
                    orderNumber: 'ID00102',
                    customerName: 'Vikram Kulkarni',
                    note: 'Damaged button compensation',
                    failureReason: 'Account number rejected',
                  ),
                ],
              ),
            );
          }
          if (options.uri.path == '/v1/admin/orders/ord-101' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderJson(id: 'ord-101', orderNumber: 'ID00101'),
            );
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: MoreSection.payments.path,
          auth: auth,
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              httpClientAdapterProvider.overrideWithValue(adapter),
              routerProvider.overrideWithValue(router),
              istClockProvider.overrideWithValue(() => fixedUtc),
            ],
          ),
        );
        await tester.pumpAndSettle();

        // Totals shown for the full filtered set.
        expect(find.text('Collected'), findsOneWidget);
        expect(find.text('₹450'), findsOneWidget);
        expect(find.text('Refunded'), findsWidgets);
        expect(find.text('₹50'), findsWidgets);
        expect(find.text('Refund pending'), findsOneWidget);
        expect(find.text('₹30'), findsOneWidget);
        expect(find.text('Failed'), findsWidgets);
        expect(find.text('₹120'), findsOneWidget);

        // Entries shown with customer, order number, reference, failure reason.
        expect(find.text('Ananya Rao'), findsOneWidget);
        expect(find.text('ID00101'), findsOneWidget);
        expect(find.text('₹250'), findsOneWidget);
        expect(find.text('Account number rejected'), findsOneWidget);

        // 1. Needs attention quick filter -> status=problem
        ledgerQueries.clear();
        await tester.tap(
          find.byKey(const ValueKey<String>('payments-filter-problem')),
        );
        await tester.pumpAndSettle();
        expect(ledgerQueries.last['status'], 'problem');

        // 2. Kind filter -> kind=REFUND
        ledgerQueries.clear();
        final kindPill = find.byKey(
          const ValueKey<String>('payments-filter-kind'),
        );
        await tester.ensureVisible(kindPill);
        await tester.tap(kindPill);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('payments-kind-option-REFUND')),
        );
        await tester.pumpAndSettle();
        expect(ledgerQueries.last['kind'], 'REFUND');

        // 3. Method filter -> method=UPI_SHOP
        ledgerQueries.clear();
        final methodPill = find.byKey(
          const ValueKey<String>('payments-filter-method'),
        );
        await tester.ensureVisible(methodPill);
        await tester.tap(methodPill);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('payments-method-option-UPI_SHOP')),
        );
        await tester.pumpAndSettle();
        expect(ledgerQueries.last['method'], 'UPI_SHOP');

        // 4. Status filter -> status=CAPTURED
        ledgerQueries.clear();
        final statusPill = find.byKey(
          const ValueKey<String>('payments-filter-status'),
        );
        await tester.ensureVisible(statusPill);
        await tester.tap(statusPill);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('payments-status-option-CAPTURED')),
        );
        await tester.pumpAndSettle();
        expect(ledgerQueries.last['status'], 'CAPTURED');

        // 5. Dates filter -> from & to
        ledgerQueries.clear();
        final datesPill = find.byKey(
          const ValueKey<String>('payments-filter-dates'),
        );
        await tester.ensureVisible(datesPill);
        await tester.tap(datesPill);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('payments-dates-preset-7')),
        );
        await tester.pump();
        await tester.tap(
          find.byKey(const ValueKey<String>('payments-dates-apply')),
        );
        await tester.pumpAndSettle();
        expect(ledgerQueries.last['from'], '2026-12-04');
        expect(ledgerQueries.last['to'], '2026-12-10');

        // 6. Debounced search -> search=ID00101
        ledgerQueries.clear();
        await tester.enterText(
          find.byKey(const ValueKey<String>('payments-search-input')),
          'ID00101',
        );
        await tester.pump(const Duration(milliseconds: 150));
        expect(ledgerQueries, isEmpty);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();
        expect(ledgerQueries.last['search'], 'ID00101');
        expect(ledgerQueries.last['kind'], 'REFUND');
        expect(ledgerQueries.last['method'], 'UPI_SHOP');

        // 7. Clear filters resets query parameters.
        ledgerQueries.clear();
        final clearBtn = find.byKey(
          const ValueKey<String>('payments-clear-filters'),
        );
        await tester.ensureVisible(clearBtn);
        await tester.tap(clearBtn);
        await tester.pumpAndSettle();
        expect(ledgerQueries.last.containsKey('kind'), isFalse);
        expect(ledgerQueries.last.containsKey('status'), isFalse);
        expect(ledgerQueries.last.containsKey('method'), isFalse);
        expect(ledgerQueries.last.containsKey('from'), isFalse);
        expect(ledgerQueries.last.containsKey('search'), isFalse);

        // Tapping a ledger row opens OrderDetailScreen.
        final row = find.byKey(
          const ValueKey<String>('ledger-row-PAYMENT-pay-1'),
        );
        await tester.ensureVisible(row);
        await tester.tap(row);
        await tester.pumpAndSettle();
        expect(find.byType(OrderDetailScreen), findsOneWidget);
      },
    );

    testWidgets('handles error + retry, empty state, and load-more paging', (
      tester,
    ) async {
      useTallPhoneView(tester);
      final auth = FakeAuthRepository.signedIn();
      addTearDown(auth.dispose);

      var shouldFail = true;
      var returnEmpty = true;

      final adapter = FakeHttpClientAdapter((options) {
        if (options.uri.path == '/v1/admin/ledger') {
          if (shouldFail) {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'statusCode': 500,
              'message': 'Database unavailable',
            }, statusCode: 500);
          }
          if (returnEmpty) {
            return FakeHttpClientAdapter.json(
              _ledgerPageJson(
                items: const <Map<String, Object?>>[],
                total: 0,
                totals: _ledgerTotalsJson(
                  capturedCount: 0,
                  capturedPaise: 0,
                  refundedCount: 0,
                  refundedPaise: 0,
                  pendingCount: 0,
                  pendingPaise: 0,
                  failedCount: 0,
                  failedPaise: 0,
                ),
              ),
            );
          }
          final page = int.parse(options.uri.queryParameters['page'] ?? '1');
          if (page == 1) {
            return FakeHttpClientAdapter.json(
              _ledgerPageJson(
                page: 1,
                pageSize: 1,
                total: 2,
                items: <Map<String, Object?>>[
                  _ledgerEntryJson(
                    id: 'p1',
                    orderNumber: 'ID00201',
                    customerName: 'Page One Customer',
                  ),
                ],
              ),
            );
          }
          return FakeHttpClientAdapter.json(
            _ledgerPageJson(
              page: 2,
              pageSize: 1,
              total: 2,
              items: <Map<String, Object?>>[
                _ledgerEntryJson(
                  id: 'p2',
                  orderNumber: 'ID00202',
                  customerName: 'Page Two Customer',
                ),
              ],
            ),
          );
        }
        return FakeHttpClientAdapter.json(null, statusCode: 404);
      });

      final router = buildAdminRouter(
        initialLocation: MoreSection.payments.path,
        auth: auth,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            httpClientAdapterProvider.overrideWithValue(adapter),
            routerProvider.overrideWithValue(router),
            istClockProvider.overrideWithValue(() => fixedUtc),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // Error state -> Retry into empty state.
      expect(find.byType(ErrorState), findsOneWidget);
      shouldFail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('No payments yet'), findsOneWidget);

      // Toggle filter & clear to load paginated data.
      returnEmpty = false;
      await tester.tap(
        find.byKey(const ValueKey<String>('payments-filter-problem')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Page One Customer'), findsOneWidget);
      expect(find.text('Page Two Customer'), findsNothing);

      final loadMore = find.byKey(const ValueKey<String>('payments-load-more'));
      await tester.scrollUntilVisible(
        loadMore,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(loadMore);
      await tester.tap(loadMore);
      await tester.pumpAndSettle();

      expect(find.text('Page Two Customer'), findsOneWidget);
    });

    testWidgets(
      'Payment mix screen shows totals, avg days to collect, all five methods, and updates date range',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final mixQueries = <Map<String, String>>[];

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/ledger') {
            return FakeHttpClientAdapter.json(
              _ledgerPageJson(items: const <Map<String, Object?>>[], total: 0),
            );
          }
          if (options.uri.path == '/v1/admin/payments/mix') {
            mixQueries.add(Map<String, String>.of(options.uri.queryParameters));
            final from = options.uri.queryParameters['from'] ?? '2026-11-11';
            final to = options.uri.queryParameters['to'] ?? '2026-12-10';
            return FakeHttpClientAdapter.json(<String, Object?>{
              'from': from,
              'to': to,
              'avgDaysToCollect': 2.4,
              'buckets': const <Map<String, Object?>>[
                <String, Object?>{
                  'bucket': 'ONLINE_BEFORE_ARRIVAL',
                  'count': 8,
                  'amountPaise': 120000,
                },
                <String, Object?>{
                  'bucket': 'UPI_AT_DOOR',
                  'count': 5,
                  'amountPaise': 75000,
                },
                <String, Object?>{
                  'bucket': 'UPI_SHOP',
                  'count': 3,
                  'amountPaise': 45000,
                },
                <String, Object?>{
                  'bucket': 'CASH',
                  'count': 4,
                  'amountPaise': 60000,
                },
                <String, Object?>{
                  'bucket': 'WAIVED',
                  'count': 1,
                  'amountPaise': 15000,
                },
              ],
            });
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: MoreSection.payments.path,
          auth: auth,
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              httpClientAdapterProvider.overrideWithValue(adapter),
              routerProvider.overrideWithValue(router),
              istClockProvider.overrideWithValue(() => fixedUtc),
            ],
          ),
        );
        await tester.pumpAndSettle();

        // Navigate from Payments -> Payment mix.
        await tester.tap(
          find.byKey(const ValueKey<String>('payments-mix-button')),
        );
        await tester.pumpAndSettle();

        // Default last-30-days IST range queried.
        expect(mixQueries.single, <String, String>{
          'from': '2026-11-11',
          'to': '2026-12-10',
        });

        // Money received excludes WAIVED (1200 + 750 + 450 + 600 = ₹3,000 across 20 payments).
        expect(find.text('₹3,000'), findsOneWidget);
        expect(find.text('2.4'), findsOneWidget);

        // All 5 methods rendered.
        expect(find.text('Online before arrival'), findsOneWidget);
        expect(find.text('UPI at the door'), findsOneWidget);
        expect(find.text('UPI to the shop QR'), findsOneWidget);
        expect(find.text('Cash'), findsOneWidget);
        expect(find.text('Waived'), findsOneWidget);

        // Switching to Last 7 days re-queries GET /v1/admin/payments/mix.
        mixQueries.clear();
        await tester.tap(find.byKey(const ValueKey<String>('mix-preset-7')));
        await tester.pumpAndSettle();
        expect(mixQueries.single, <String, String>{
          'from': '2026-12-04',
          'to': '2026-12-10',
        });
      },
    );
  });
}
