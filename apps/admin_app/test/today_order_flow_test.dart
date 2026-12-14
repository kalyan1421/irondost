import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

/// End-to-end provider wiring test: uses the real AuthRepository, Dio, IronDostAdminApi,
/// GoRouter, TodayBoardNotifier, and OrderDetailNotifier with only [httpClientAdapterProvider]
/// (and [istClockProvider]) overridden.
void main() {
  testWidgets(
    'dev sign-in through real providers opens Today with one pickup and tapping it opens Order detail',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues(<String, String>{});
      final fixedUtc = DateTime.utc(2026, 12, 9, 4, 0); // 2026-12-09 09:30 IST
      final seenAuthHeaders = <String?>[];

      final pickupOrder = testOrderJson(
        id: 'ord-flow-1',
        orderNumber: 'ID00901',
        status: 'PENDING',
        pickupDate: '2026-12-09',
        pickupSlot: 'MORNING',
        pickupSlotLabel: '07:00–11:00',
        customer: const <String, Object?>{
          'id': 'cust-flow-1',
          'name': 'Lakshmi Prasad',
          'phone': '+919876501234',
        },
        pickupAddress: testAddressJson(
          area: 'Banjara Hills',
          formatted:
              'House 14, Road No 10, Banjara Hills, Hyderabad 500034',
          landmark: 'Beside City Library',
        ),
        careNote: 'Starch cotton shirts lightly',
      );

      final adapter = FakeHttpClientAdapter((options) {
        seenAuthHeaders.add(options.headers['Authorization'] as String?);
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
            testDashboardJson(pickupsToday: 1, ordersToday: 1),
          );
        }

        if (path == '/v1/admin/orders') {
          final statuses =
              options.uri.queryParametersAll['status'] ?? const <String>[];
          if (statuses.contains('PENDING')) {
            return FakeHttpClientAdapter.json(
              testOrderPageJson(<Map<String, Object?>>[pickupOrder]),
            );
          }
          return FakeHttpClientAdapter.json(
            testOrderPageJson(const <Map<String, Object?>>[]),
          );
        }

        if (path == '/v1/admin/orders/ord-flow-1') {
          return FakeHttpClientAdapter.json(pickupOrder);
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

      // Starts signed out on SignInScreen; complete dev sign-in through the real providers.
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

      // Redirected to Today board showing the scheduled pickup.
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(seenAuthHeaders, contains('Bearer dev:+919000000001'));
      expect(find.text('Lakshmi Prasad'), findsWidgets);
      expect(find.text('ID00901'), findsWidgets);

      final pickupRow = find.byKey(
        const ValueKey<String>('today-order-row-ord-flow-1'),
      );
      await tester.scrollUntilVisible(
        pickupRow,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(pickupRow);
      await tester.pumpAndSettle();
      await tester.tap(pickupRow);
      await tester.pumpAndSettle();

      // Order detail renders full order cards and pinned next-step button.
      expect(find.byType(OrderDetailScreen), findsOneWidget);
      expect(find.text('ID00901'), findsWidgets);
      expect(find.text('Lakshmi Prasad'), findsOneWidget);
      expect(
        find.text('House 14, Road No 10, Banjara Hills, Hyderabad 500034'),
        findsOneWidget,
      );
      expect(find.text('Landmark: Beside City Library'), findsOneWidget);
      expect(find.text('Mark picked up'), findsOneWidget);
    },
  );
}
