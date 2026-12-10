import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

Map<String, Object?> _settingsJson({
  int minOrderPaise = 20000,
  int deliveryFeePaise = 4000,
  int? freeDeliveryAbovePaise = 49900,
}) {
  return <String, Object?>{
    'adjustmentExpiryHours': 12,
    'issueFirstResponseHours': 4,
    'minOrderPaise': minOrderPaise,
    'deliveryFeePaise': deliveryFeePaise,
    'freeDeliveryAbovePaise': freeDeliveryAbovePaise,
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
    'updatedAt': '2026-12-09T12:00:00.000Z',
  };
}

/// Widget tests for Business settings (`/more/settings`).
///
/// Uses only pre-G38 imports so it compiles and fails RED on the pre-G38 codebase.
void main() {
  final fixedUtc = DateTime.utc(2026, 12, 10, 6, 0);

  const forbiddenDispatchKeys = <String>{
    'dispatchMode',
    'singlePartnerId',
    'dispatchLeadMinutes',
    'dispatchBatchSize',
    'offerTimeoutSeconds',
    'dispatchRetryMinutes',
    'driverMaxActiveLegs',
    'driverLocationMaxAgeMinutes',
    'cashSoftCapPaise',
  };

  group('SettingsScreen', () {
    testWidgets(
      'SUPER_ADMIN edits rupee fields, clears freeDeliveryAbovePaise to explicit null, sends only changed keys after strong confirm, and runs check-address',
      (tester) async {
        useTallPhoneView(tester);
        final auth = FakeAuthRepository.signedIn(
          user: testAdminUser(role: Role.superAdmin),
        );
        addTearDown(auth.dispose);

        var currentSettings = _settingsJson();
        final patchedBodies = <Map<String, Object?>>[];
        final checkBodies = <Map<String, Object?>>[];

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/settings' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(currentSettings);
          }
          if (path == '/v1/admin/settings' && options.method == 'PATCH') {
            final rawBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            patchedBodies.add(rawBody);
            currentSettings = <String, Object?>{
              ...currentSettings,
              ...rawBody,
              'updatedAt': '2026-12-10T06:00:00.000Z',
            };
            return FakeHttpClientAdapter.json(currentSettings);
          }
          if (path == '/v1/admin/settings/check-address' &&
              options.method == 'POST') {
            final rawBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            checkBodies.add(rawBody);
            return FakeHttpClientAdapter.json(<String, Object?>{
              'served': true,
              'reason': null,
              'distanceKm': 2.4,
              'verified': true,
            });
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: MoreSection.settings.path,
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

        // 1. No dispatch or partner settings shown anywhere.
        expect(find.textContaining('Dispatch'), findsNothing);
        expect(find.textContaining('Cash held by partners'), findsNothing);

        // 2. Edit minimum order to ₹25.50 (2550 paise) and clear free-travel threshold.
        final minOrderInput = find.byKey(
          const ValueKey<String>('settings-input-minOrderPaise'),
        );
        final freeDeliveryInput = find.byKey(
          const ValueKey<String>('settings-input-freeDeliveryAbovePaise'),
        );
        await tester.ensureVisible(minOrderInput);
        await tester.enterText(minOrderInput, '25.50');
        await tester.ensureVisible(freeDeliveryInput);
        await tester.enterText(freeDeliveryInput, '');
        await tester.pump();

        final saveBtn = find.byKey(
          const ValueKey<String>('settings-save-button'),
        );
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        // 3. Strong confirm lists the exact changes and requires acknowledgement before PATCHing.
        expect(find.text('Apply business settings changes?'), findsOneWidget);
        expect(find.textContaining('₹25.50'), findsWidgets);
        expect(find.textContaining('Never free'), findsWidgets);
        expect(patchedBodies, isEmpty);

        final confirmSaveBtn = find.byKey(
          const ValueKey<String>('settings-confirm-save'),
        );
        await tester.tap(confirmSaveBtn);
        await tester.pumpAndSettle();
        expect(patchedBodies, isEmpty);

        await tester.tap(
          find.byKey(const ValueKey<String>('settings-confirm-ack')),
        );
        await tester.pumpAndSettle();
        await tester.tap(confirmSaveBtn);
        await tester.pumpAndSettle();

        expect(patchedBodies, hasLength(1));
        final patch = patchedBodies.single;
        expect(
          patch,
          equals(<String, Object?>{
            'minOrderPaise': 2550,
            'freeDeliveryAbovePaise': null,
          }),
        );
        for (final forbidden in forbiddenDispatchKeys) {
          expect(patch.containsKey(forbidden), isFalse);
        }

        // 4. Check-address tool posts coordinates + PIN code and displays verdict.
        final latInput = find.byKey(
          const ValueKey<String>('check-address-latitude'),
        );
        final lngInput = find.byKey(
          const ValueKey<String>('check-address-longitude'),
        );
        final pinInput = find.byKey(
          const ValueKey<String>('check-address-pincode'),
        );
        await tester.scrollUntilVisible(
          latInput,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.enterText(latInput, '17.4200');
        await tester.enterText(lngInput, '78.4500');
        await tester.enterText(pinInput, '500034');
        await tester.pump();

        final checkBtn = find.byKey(
          const ValueKey<String>('check-address-submit'),
        );
        await tester.ensureVisible(checkBtn);
        await tester.tap(checkBtn);
        await tester.pumpAndSettle();

        expect(checkBodies, hasLength(1));
        expect(checkBodies.single['pincode'], '500034');
        expect(checkBodies.single['latitude'], 17.42);
        expect(checkBodies.single['longitude'], 78.45);
        expect(
          find.byKey(const ValueKey<String>('check-address-result')),
          findsOneWidget,
        );
        expect(find.text('Served'), findsOneWidget);
        expect(find.textContaining('2.4 km from the centre'), findsOneWidget);
      },
    );

    testWidgets('ADMIN sees read-only values and no Save button', (
      tester,
    ) async {
      useTallPhoneView(tester);
      final auth = FakeAuthRepository.signedIn(
        user: testAdminUser(role: Role.admin),
      );
      addTearDown(auth.dispose);

      final adapter = FakeHttpClientAdapter((options) {
        if (options.uri.path == '/v1/admin/settings' &&
            options.method == 'GET') {
          return FakeHttpClientAdapter.json(_settingsJson());
        }
        return FakeHttpClientAdapter.json(null, statusCode: 404);
      });

      final router = buildAdminRouter(
        initialLocation: MoreSection.settings.path,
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

      expect(
        find.byKey(const ValueKey<String>('settings-readonly-banner')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('settings-save-button')),
        findsNothing,
      );

      final minOrderField = tester.widget<TextField>(
        find.byKey(const ValueKey<String>('settings-input-minOrderPaise')),
      );
      expect(minOrderField.enabled, isFalse);
    });
  });
}
