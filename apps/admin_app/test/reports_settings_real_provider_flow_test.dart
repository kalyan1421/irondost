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
/// dev sign-in → More → Settings → change minimum order → saved.
///
/// Uses only pre-G38 imports so it compiles and executes RED on the pre-G38 codebase.
void main() {
  testWidgets(
    'dev sign-in -> More -> Settings -> change minimum order -> saved',
    (tester) async {
      useTallPhoneView(tester);
      FlutterSecureStorage.setMockInitialValues(<String, String>{});
      final fixedUtc = DateTime.utc(2026, 12, 10, 6, 0);

      var minOrderPaise = 20000;
      Map<String, Object?>? patchedSettingsBody;
      String? patchAuthHeader;

      Map<String, Object?> buildSettingsJson() {
        return <String, Object?>{
          'adjustmentExpiryHours': 12,
          'issueFirstResponseHours': 4,
          'minOrderPaise': minOrderPaise,
          'deliveryFeePaise': 4000,
          'freeDeliveryAbovePaise': 49900,
          'minTurnaroundHours': 48,
          'bookingCutoffMinutes': 30,
          'maxAdvanceDays': 7,
          'dispatchLeadMinutes': 30,
          'dispatchBatchSize': 3,
          'offerTimeoutSeconds': 45,
          'dispatchRetryMinutes': 5,
          'driverMaxActiveLegs': 4,
          'driverLocationMaxAgeMinutes': 15,
          'supportPhone': '+919876543210',
          'supportEmail': 'help@irondost.in',
          'serviceCenterLatitude': 17.4126,
          'serviceCenterLongitude': 78.4482,
          'serviceRadiusKm': 6.0,
          'servicePincodes': <String>['500033', '500034'],
          'pickupCapacityPerSlot': 12,
          'expressEnabled': true,
          'expressTurnaroundHours': 24,
          'expressSurchargePercent': 50,
          'expressMinFeePaise': 3000,
          'cashSoftCapPaise': 500000,
          'dispatchMode': 'MANUAL',
          'singlePartnerId': null,
          'orderEmailEnabled': true,
          'orderEmailRecipients': <String>['orders@irondost.in'],
          'orderEmailSubject': 'New order {orderNumber}',
          'orderEmailConfigured': true,
          'updatedAt': minOrderPaise == 20000
              ? '2026-12-09T12:00:00.000Z'
              : '2026-12-10T06:00:00.000Z',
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
          return FakeHttpClientAdapter.json(
            testOrderPageJson(const <Map<String, Object?>>[]),
          );
        }

        if (path == '/v1/admin/settings' && options.method == 'GET') {
          return FakeHttpClientAdapter.json(buildSettingsJson());
        }

        if (path == '/v1/admin/settings' && options.method == 'PATCH') {
          patchAuthHeader = options.headers['Authorization'] as String?;
          patchedSettingsBody =
              jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
          minOrderPaise = (patchedSettingsBody!['minOrderPaise']! as num)
              .toInt();
          return FakeHttpClientAdapter.json(buildSettingsJson());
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

      // 1. Dev sign-in through real DefaultAuthRepository + real Dio + real GoRouter.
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

      // 2. Navigate to More -> Settings.
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('More'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(MoreScreen), findsOneWidget);

      final settingsRow = find.byKey(const ValueKey<String>('more-settings'));
      await tester.ensureVisible(settingsRow);
      await tester.tap(settingsRow);
      await tester.pumpAndSettle();

      // 3. Change minimum order from ₹200 to ₹350 -> Save -> Strong confirm -> Saved.
      final minOrderInput = find.byKey(
        const ValueKey<String>('settings-input-minOrderPaise'),
      );
      await tester.ensureVisible(minOrderInput);
      final initialField = tester.widget<TextField>(minOrderInput);
      expect(initialField.controller?.text, '200');

      await tester.enterText(minOrderInput, '350');
      await tester.pump();

      final saveBtn = find.byKey(
        const ValueKey<String>('settings-save-button'),
      );
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('settings-confirm-ack')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('settings-confirm-save')),
      );
      await tester.pumpAndSettle();

      expect(patchAuthHeader, 'Bearer dev:+919000000001');
      expect(patchedSettingsBody, <String, Object?>{'minOrderPaise': 35000});
      expect(find.text('Settings saved'), findsOneWidget);
      final updatedField = tester.widget<TextField>(minOrderInput);
      expect(updatedField.controller?.text, '350');
    },
  );
}
