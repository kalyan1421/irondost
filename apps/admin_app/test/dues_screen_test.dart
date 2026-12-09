import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

Map<String, Object?> _dueItemJson({
  String orderId = 'ord-due-1',
  String orderNumber = 'ID00401',
  String customerId = 'cust-401',
  String? customerName = 'Srinivas Reddy',
  String? customerPhone = '+919876504401',
  int duePaise = 32000,
  String deliveredAt = '2026-12-05T06:00:00.000Z',
  int daysOverdue = 5,
  String? remindedAt24 = '2026-12-06T06:00:00.000Z',
  String? remindedAt72,
  bool waived = false,
  bool pendingUpi = false,
  String? pendingUpiPaymentId,
}) {
  return <String, Object?>{
    'orderId': orderId,
    'orderNumber': orderNumber,
    'customer': <String, Object?>{
      'id': customerId,
      'name': customerName,
      'phone': customerPhone,
    },
    'duePaise': duePaise,
    'deliveredAt': deliveredAt,
    'daysOverdue': daysOverdue,
    'remindedAt24': remindedAt24,
    'remindedAt72': remindedAt72,
    'waived': waived,
    'pendingUpi': pendingUpi,
    'pendingUpiPaymentId': pendingUpiPaymentId,
  };
}

/// Widget tests for Dues screen (`/more/dues`): summary, rows, filters, tap opens customer, and link to order.
///
/// Uses only pre-G36 imports so it compiles and executes RED on the pre-G36 codebase.
void main() {
  final fixedUtc = DateTime.utc(2026, 12, 10, 6, 0);

  group('DuesScreen', () {
    testWidgets(
      'displays summary and rows, applies filters, tapping row opens customer, and Open order opens OrderDetailScreen',
      (tester) async {
        useTallPhoneView(tester);
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final duesQueries = <Map<String, String>>[];

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/dues/summary' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'totalDuePaise': 54000,
              'count': 2,
              'oldestDays': 5,
            });
          }
          if (path == '/v1/admin/dues' && options.method == 'GET') {
            duesQueries.add(
              Map<String, String>.of(options.uri.queryParameters),
            );
            return FakeHttpClientAdapter.json(<String, Object?>{
              'items': <Map<String, Object?>>[
                _dueItemJson(
                  orderId: 'ord-due-1',
                  orderNumber: 'ID00401',
                  customerId: 'cust-401',
                  customerName: 'Srinivas Reddy',
                  customerPhone: '+919876504401',
                  duePaise: 32000,
                  daysOverdue: 5,
                  pendingUpi: true,
                  pendingUpiPaymentId: 'pay-upi-401',
                ),
                _dueItemJson(
                  orderId: 'ord-due-2',
                  orderNumber: 'ID00402',
                  customerId: 'cust-402',
                  customerName: 'Kavitha Sharma',
                  customerPhone: '+919876504402',
                  duePaise: 22000,
                  daysOverdue: 1,
                ),
              ],
              'page': 1,
              'pageSize': 20,
              'total': 2,
              'totalDuePaise': 54000,
            });
          }
          if (path == '/v1/admin/customers/cust-401' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'id': 'cust-401',
              'phone': '+919876504401',
              'phoneVerified': true,
              'name': 'Srinivas Reddy',
              'email': 'srinivas@example.com',
              'role': 'CUSTOMER',
              'isActive': true,
              'isProfileComplete': true,
              'offersPush': true,
              'createdAt': '2026-06-01T00:00:00.000Z',
              'referredBy': null,
            });
          }
          if (path == '/v1/admin/customers/cust-401/addresses' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(const <Object?>[]);
          }
          if (path == '/v1/admin/orders' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderPageJson(const <Map<String, Object?>>[]),
            );
          }
          if (path == '/v1/admin/orders/ord-due-2' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-due-2',
                orderNumber: 'ID00402',
                status: 'DELIVERED',
                totalPaise: 22000,
                paidPaise: 0,
                amountDuePaise: 22000,
                dueState: 'DUE_AFTER_DELIVERY',
              ),
            );
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: MoreSection.dues.path,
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

        // Summary tiles rendered.
        expect(find.text('Total due'), findsOneWidget);
        expect(find.text('₹540'), findsWidgets);
        expect(find.text('Orders in dues'), findsOneWidget);
        expect(find.text('5 days'), findsOneWidget);

        // Rows rendered.
        expect(find.text('Srinivas Reddy'), findsOneWidget);
        expect(find.text('+91 98765 04401'), findsOneWidget);
        expect(find.text('₹320'), findsOneWidget);
        expect(find.text('UPI waiting for you'), findsOneWidget);
        expect(find.text('Kavitha Sharma'), findsOneWidget);
        expect(find.text('₹220'), findsOneWidget);

        // Toggle Include waived filter -> includeWaived=true
        duesQueries.clear();
        await tester.tap(
          find.byKey(const ValueKey<String>('dues-filter-include-waived')),
        );
        await tester.pumpAndSettle();
        expect(duesQueries.last['includeWaived'], 'true');

        // Tap row opens the customer detail screen (/more/customers/cust-401).
        final firstRow = find.byKey(
          const ValueKey<String>('dues-row-ord-due-1'),
        );
        await tester.ensureVisible(firstRow);
        await tester.tap(firstRow);
        await tester.pumpAndSettle();

        expect(router.state.uri.path, '/more/customers/cust-401');
        expect(find.text('srinivas@example.com'), findsOneWidget);

        // Go back to Dues and tap "Open order" link on ord-due-2 -> opens OrderDetailScreen.
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        final openOrderBtn = find.byKey(
          const ValueKey<String>('dues-open-order-ord-due-2'),
        );
        await tester.scrollUntilVisible(
          openOrderBtn,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.ensureVisible(openOrderBtn);
        await tester.tap(openOrderBtn);
        await tester.pumpAndSettle();

        expect(find.byType(OrderDetailScreen), findsOneWidget);
        expect(find.text('ID00402'), findsWidgets);
      },
    );
  });
}
