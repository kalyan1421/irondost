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
/// dev sign-in -> Today -> Order detail (OUT_FOR_DELIVERY, nothing due)
/// -> Mark delivered with 4-digit code -> Order detail shows Delivered (no next-step button).
///
/// Uses only pre-G34 imports/symbols so it compiles and runs unchanged on the pre-G34 tree
/// (where it fails because tapping "Mark delivered" opened the G33 "Coming in the next update" sheet).
void main() {
  testWidgets(
    'dev sign-in -> order detail (OUT_FOR_DELIVERY, nothing due) -> deliver with code -> detail shows Delivered',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues(<String, String>{});
      final fixedUtc = DateTime.utc(2026, 12, 9, 6, 0); // 2026-12-09 11:30 IST

      var currentStatus = 'OUT_FOR_DELIVERY';
      String? deliveredAt;
      Map<String, Object?>? postedStatusBody;

      Map<String, Object?> buildOrder() {
        return <String, Object?>{
          ...testOrderJson(
            id: 'ord-deliver-e2e',
            orderNumber: 'ID00955',
            status: currentStatus,
            pickupDate: '2026-12-08',
            deliveryDate: '2026-12-09',
            deliverySlot: 'NOON',
            deliverySlotLabel: '11:00–16:00',
            totalPaise: 15000,
            paidPaise: 15000,
            amountDuePaise: 0,
            dueState: 'NONE',
            paymentMethod: 'ONLINE',
            paymentStatus: 'PAID',
            deliveryCode: '4821',
            allowedNextStatuses: currentStatus == 'DELIVERED'
                ? const <String>[]
                : const <String>['DELIVERED', 'READY_FOR_DELIVERY', 'CANCELLED'],
            customer: const <String, Object?>{
              'id': 'cust-955',
              'name': 'Deepa Menon',
              'phone': '+919876509955',
            },
          ),
          'deliveredAt': deliveredAt,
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
          return FakeHttpClientAdapter.json(
            testDashboardJson(
              deliveriesToday: currentStatus == 'DELIVERED' ? 0 : 1,
              ordersToday: 1,
            ),
          );
        }

        if (path == '/v1/admin/orders') {
          final statuses =
              options.uri.queryParametersAll['status'] ?? const <String>[];
          if (currentStatus == 'OUT_FOR_DELIVERY' &&
              statuses.contains('OUT_FOR_DELIVERY')) {
            return FakeHttpClientAdapter.json(
              testOrderPageJson(<Map<String, Object?>>[buildOrder()]),
            );
          }
          return FakeHttpClientAdapter.json(
            testOrderPageJson(const <Map<String, Object?>>[]),
          );
        }

        if (path == '/v1/admin/orders/ord-deliver-e2e' &&
            options.method == 'GET') {
          return FakeHttpClientAdapter.json(buildOrder());
        }

        if (path == '/v1/admin/orders/ord-deliver-e2e/status' &&
            options.method == 'POST') {
          postedStatusBody =
              jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
          expect(postedStatusBody!['code'], '4821');
          currentStatus = 'DELIVERED';
          deliveredAt = '2026-12-09T06:05:00.000Z';
          return FakeHttpClientAdapter.json(buildOrder());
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

      // 2. Today board shows the OUT_FOR_DELIVERY order; open its detail screen.
      expect(find.byType(TodayScreen), findsOneWidget);
      final rowFinder = find.byKey(
        const ValueKey<String>('today-order-row-ord-deliver-e2e'),
      );
      await tester.scrollUntilVisible(
        rowFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(rowFinder);
      await tester.pumpAndSettle();
      await tester.tap(rowFinder);
      await tester.pumpAndSettle();

      // 3. Order detail renders "Mark delivered" pinned next-step button.
      expect(find.byType(OrderDetailScreen), findsOneWidget);
      final nextStepButton = find.byKey(
        const ValueKey<String>('order-detail-next-step-button'),
      );
      expect(
        find.descendant(
          of: nextStepButton,
          matching: find.text('Mark delivered'),
        ),
        findsOneWidget,
      );

      // 4. Open Delivery flow (must NOT show old G33 "Coming in the next update" sheet).
      await tester.tap(nextStepButton);
      await tester.pumpAndSettle();
      expect(find.text('Coming in the next update'), findsNothing);

      // Enter the customer's 4-digit code and confirm delivery.
      final codeInput = find.byKey(
        const ValueKey<String>('delivery-code-input'),
      );
      expect(codeInput, findsOneWidget);
      await tester.enterText(codeInput, '4821');
      await tester.pump();

      final confirmButton = find.byKey(
        const ValueKey<String>('delivery-confirm-button'),
      );
      await tester.ensureVisible(confirmButton);
      await tester.tap(confirmButton);
      await tester.pumpAndSettle();

      // 5. Verify exact POST body and that OrderDetailScreen now shows Delivered with no next-step button.
      expect(postedStatusBody, <String, Object?>{
        'status': 'DELIVERED',
        'code': '4821',
      });
      expect(find.byType(OrderDetailScreen), findsOneWidget);
      expect(find.text('Delivered'), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        findsNothing,
      );
    },
  );
}
