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
/// dev sign-in → More → Catalogue → edit an item price → saved.
///
/// Uses only pre-G37 imports so it compiles and executes RED on the pre-G37 codebase.
void main() {
  testWidgets(
    'dev sign-in -> More -> Catalogue -> edit an item price -> saved',
    (tester) async {
      useTallPhoneView(tester);
      FlutterSecureStorage.setMockInitialValues(<String, String>{});
      final fixedUtc = DateTime.utc(2026, 12, 10, 6, 0);

      var shirtPricePaise = 1500;
      Map<String, Object?>? patchedItemBody;

      Map<String, Object?> buildCatalogCategory() {
        return <String, Object?>{
          'id': 'cat-iron',
          'name': 'Steam Ironing',
          'slug': 'steam-ironing',
          'imageUrl': null,
          'sortOrder': 0,
          'isActive': true,
          'turnaroundHours': 48,
          'customTurnaroundHours': null,
          'expressAllowed': true,
          'items': <Map<String, Object?>>[
            <String, Object?>{
              'id': 'item-shirt',
              'categoryId': 'cat-iron',
              'name': 'Cotton Shirt',
              'description': 'Crisp steam press',
              'unit': 'PIECE',
              'pricePaise': shirtPricePaise,
              'offerPricePaise': null,
              'effectivePricePaise': shirtPricePaise,
              'imageUrl': null,
              'sortOrder': 0,
              'isActive': true,
            },
          ],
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

        if (path == '/v1/admin/catalog' && options.method == 'GET') {
          return FakeHttpClientAdapter.json(<Map<String, Object?>>[
            buildCatalogCategory(),
          ]);
        }

        if (path == '/v1/admin/catalog/items/item-shirt' &&
            options.method == 'PATCH') {
          patchedItemBody =
              jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
          shirtPricePaise = (patchedItemBody!['pricePaise']! as num).toInt();
          final items =
              buildCatalogCategory()['items']! as List<Map<String, Object?>>;
          return FakeHttpClientAdapter.json(items.single);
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

      // 1. Dev sign-in through real AuthRepository + real Dio + real GoRouter.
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

      // 2. Navigate to More -> Catalogue and prices.
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('More'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(MoreScreen), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('more-catalogue')));
      await tester.pumpAndSettle();

      expect(find.text('Cotton Shirt'), findsOneWidget);
      expect(find.text('₹15'), findsOneWidget);

      // 3. Open Edit item -> change price to ₹25.50 -> Save -> Confirm -> refreshed list shows ₹25.50.
      await tester.tap(
        find.byKey(const ValueKey<String>('catalogue-item-edit-item-shirt')),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('item-price-input')),
        '25.50',
      );
      await tester.pump();

      final saveBtn = find.byKey(const ValueKey<String>('item-save-button'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('catalogue-confirm-action-button')),
      );
      await tester.pumpAndSettle();

      expect(patchedItemBody, isNotNull);
      expect(patchedItemBody!['pricePaise'], 2550);
      expect(find.text('₹25.50'), findsOneWidget);
    },
  );
}
