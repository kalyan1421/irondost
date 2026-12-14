import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

/// Real-provider end-to-end flow test:
/// dev sign-in → Orders tab → debounced search → open Order detail → More actions → cancel with a reason.
///
/// Uses only pre-G35 imports/symbols so it compiles and executes RED on the pre-G35 codebase.
void main() {
  testWidgets(
    'dev sign-in -> Orders -> search -> open -> cancel with a reason',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues(<String, String>{});
      final fixedUtc = DateTime.utc(2026, 12, 9, 6, 0); // 2026-12-09 11:30 IST

      var currentStatus = 'PENDING';
      String? cancelReason;
      Map<String, Object?>? postedCancelBody;
      final recordedSearches = <String?>[];

      final otherOrder = testOrderJson(
        id: 'ord-other-1',
        orderNumber: 'ID00911',
        status: 'PENDING',
        customer: const <String, Object?>{
          'id': 'cust-911',
          'name': 'Arjun Shetty',
          'phone': '+919876509911',
        },
      );

      Map<String, Object?> buildTargetOrder() {
        return <String, Object?>{
          ...testOrderJson(
            id: 'ord-cancel-e2e',
            orderNumber: 'ID00988',
            status: currentStatus,
            pickupDate: '2026-12-10',
            deliveryDate: '2026-12-11',
            totalPaise: 15000,
            paidPaise: 0,
            amountDuePaise: currentStatus == 'CANCELLED' ? 0 : 15000,
            dueState: currentStatus == 'CANCELLED' ? 'NONE' : 'PAY_AT_DELIVERY',
            allowedNextStatuses: currentStatus == 'CANCELLED'
                ? const <String>[]
                : const <String>['PICKED_UP', 'CANCELLED'],
            customer: const <String, Object?>{
              'id': 'cust-988',
              'name': 'Meera Krishnan',
              'phone': '+919876509988',
            },
          ),
          'cancelReason': cancelReason,
        };
      }

      final adapter = FakeHttpClientAdapter((options) {
        final path = options.uri.path;

        if (path == '/v1/auth/session') {
          return FakeHttpClientAdapter.json(<String, Object?>{
            'id': '6f1c2d3e-0000-4000-8000-000000000001',
            'phone': '+919000000001',
            'phoneVerified': true,
            'name': 'Owner',
            'email': 'owner@irondost.in',
            'role': 'SUPER_ADMIN',
            'isActive': true,
            'isProfileComplete': true,
            'offersPush': false,
            'createdAt': '2026-12-01T00:00:00.000Z',
          });
        }

        if (path == '/v1/app-versions') {
          return FakeHttpClientAdapter.json(<String, Object?>{
            'app': 'ADMIN',
            'platform': 'ANDROID',
            'minVersion': '1.0.0',
            'latestVersion': '1.0.0',
            'storeUrl': null,
            'message': null,
          });
        }

        if (path == '/v1/admin/dashboard') {
          return FakeHttpClientAdapter.json(testDashboardJson());
        }

        if (path == '/v1/admin/orders' && options.method == 'GET') {
          final search = options.uri.queryParameters['search'];
          final excludeCancelled =
              options.uri.queryParameters['excludeCancelled'] == 'true';
          if (options.uri.queryParameters['pageSize'] == '25') {
            recordedSearches.add(search);
          }

          final allOrders = <Map<String, Object?>>[
            otherOrder,
            if (!excludeCancelled || currentStatus != 'CANCELLED')
              buildTargetOrder(),
          ];
          final filtered = (search == null || search.isEmpty)
              ? allOrders
              : allOrders
                    .where(
                      (o) =>
                          (o['orderNumber'] as String).contains(search) ||
                          ((o['customer'] as Map<String, Object?>)['name']
                                  as String)
                              .toLowerCase()
                              .contains(search.toLowerCase()),
                    )
                    .toList();
          return FakeHttpClientAdapter.json(<String, Object?>{
            'items': filtered,
            'page': 1,
            'pageSize': 25,
            'total': filtered.length,
          });
        }

        if (path == '/v1/admin/orders/ord-cancel-e2e' &&
            options.method == 'GET') {
          return FakeHttpClientAdapter.json(buildTargetOrder());
        }

        if (path == '/v1/admin/orders/ord-cancel-e2e/status' &&
            options.method == 'POST') {
          postedCancelBody =
              jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
          currentStatus = 'CANCELLED';
          cancelReason = postedCancelBody!['note'] as String?;
          return FakeHttpClientAdapter.json(buildTargetOrder());
        }

        return FakeHttpClientAdapter.json(null, statusCode: 404);
      });

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [
            httpClientAdapterProvider.overrideWithValue(adapter),
            istClockProvider.overrideWithValue(() => fixedUtc),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // 1. Dev sign-in through real AuthRepository + Dio + GoRouter.
      expect(find.byType(SignInScreen), findsOneWidget);
      final devPhoneField = find.byKey(
        const ValueKey<String>('sign-in-dev-phone'),
      );
      final devSubmit = find.byKey(
        const ValueKey<String>('sign-in-dev-submit'),
      );
      await tester.ensureVisible(devSubmit);
      await tester.enterText(devPhoneField, '9000000001');
      await tester.tap(devSubmit);
      await tester.pumpAndSettle();
      expect(find.byType(TodayScreen), findsOneWidget);

      // 2. Navigate to Orders tab.
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Orders'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(OrdersScreen), findsOneWidget);
      expect(find.text('ID00911'), findsOneWidget);
      expect(find.text('ID00988'), findsOneWidget);

      // 3. Debounced search narrows list to ID00988.
      await tester.enterText(
        find.byKey(const ValueKey<String>('orders-search-input')),
        'ID00988',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(recordedSearches, contains('ID00988'));
      expect(find.text('ID00911'), findsNothing);
      final targetRow = find.byKey(
        const ValueKey<String>('orders-row-ord-cancel-e2e'),
      );
      expect(targetRow, findsOneWidget);

      // 4. Open OrderDetailScreen.
      await tester.tap(targetRow);
      await tester.pumpAndSettle();
      expect(find.byType(OrderDetailScreen), findsOneWidget);

      // 5. Open More actions -> Cancel order -> provide reason -> confirm.
      await tester.tap(
        find.byKey(
          const ValueKey<String>('order-detail-more-actions-button'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('order-action-cancel')),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('order-cancel-reason-input')),
        'Customer asked to reschedule next week',
      );
      await tester.pump();

      await tester.tap(
        find.byKey(const ValueKey<String>('order-cancel-confirm-button')),
      );
      await tester.pumpAndSettle();

      expect(postedCancelBody, <String, Object?>{
        'status': 'CANCELLED',
        'note': 'Customer asked to reschedule next week',
      });
      expect(find.byType(OrderDetailScreen), findsOneWidget);
      expect(find.text('Cancelled'), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        findsNothing,
      );
    },
  );
}
