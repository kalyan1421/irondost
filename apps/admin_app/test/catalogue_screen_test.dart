import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

Map<String, Object?> _itemJson({
  required String id,
  required String categoryId,
  required String name,
  String? description,
  String unit = 'PIECE',
  required int pricePaise,
  int? offerPricePaise,
  String? imageUrl,
  int sortOrder = 0,
  bool isActive = true,
}) {
  return <String, Object?>{
    'id': id,
    'categoryId': categoryId,
    'name': name,
    'description': description,
    'unit': unit,
    'pricePaise': pricePaise,
    'offerPricePaise': offerPricePaise,
    'effectivePricePaise': offerPricePaise ?? pricePaise,
    'imageUrl': imageUrl,
    'sortOrder': sortOrder,
    'isActive': isActive,
  };
}

Map<String, Object?> _categoryJson({
  required String id,
  required String name,
  required String slug,
  String? imageUrl,
  int sortOrder = 0,
  bool isActive = true,
  int turnaroundHours = 48,
  int? customTurnaroundHours,
  bool expressAllowed = true,
  List<Map<String, Object?>> items = const <Map<String, Object?>>[],
}) {
  return <String, Object?>{
    'id': id,
    'name': name,
    'slug': slug,
    'imageUrl': imageUrl,
    'sortOrder': sortOrder,
    'isActive': isActive,
    'turnaroundHours': turnaroundHours,
    'customTurnaroundHours': customTurnaroundHours,
    'expressAllowed': expressAllowed,
    'items': items,
  };
}

/// Widget tests for Catalogue and prices (`/more/catalogue`).
///
/// Uses only pre-G37 imports so it compiles and fails RED on the pre-G37 codebase.
void main() {
  final fixedUtc = DateTime.utc(2026, 12, 10, 6, 0);

  group('CatalogueScreen', () {
    testWidgets(
      'groups items by category, adds and edits items with rupee-to-paise conversion, toggles active sending only isActive, and requires confirm to delete',
      (tester) async {
        useTallPhoneView(tester);
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final categories = <Map<String, Object?>>[
          _categoryJson(
            id: 'cat-iron',
            name: 'Steam Ironing',
            slug: 'steam-ironing',
            sortOrder: 0,
            expressAllowed: true,
            items: <Map<String, Object?>>[
              _itemJson(
                id: 'item-shirt',
                categoryId: 'cat-iron',
                name: 'Cotton Shirt',
                unit: 'PIECE',
                pricePaise: 1500,
                sortOrder: 0,
                isActive: true,
              ),
            ],
          ),
          _categoryJson(
            id: 'cat-dry',
            name: 'Dry Cleaning',
            slug: 'dry-cleaning',
            sortOrder: 1,
            turnaroundHours: 72,
            customTurnaroundHours: 72,
            expressAllowed: false,
            items: <Map<String, Object?>>[
              _itemJson(
                id: 'item-suit',
                categoryId: 'cat-dry',
                name: 'Two-Piece Suit',
                unit: 'SET',
                pricePaise: 35000,
                offerPricePaise: 29900,
                sortOrder: 0,
                isActive: true,
              ),
            ],
          ),
        ];

        Map<String, Object?>? createdCategoryBody;
        Map<String, Object?>? createdItemBody;
        final patchedItemBodies = <Map<String, Object?>>[];
        final deletedItemIds = <String>[];

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/catalog' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              categories
                  .map(
                    (c) => <String, Object?>{
                      ...c,
                      'items': List<Map<String, Object?>>.of(
                        c['items']! as List<Map<String, Object?>>,
                      ),
                    },
                  )
                  .toList(),
            );
          }
          if (path == '/v1/admin/settings' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'adjustmentExpiryHours': 24,
              'issueFirstResponseHours': 4,
              'minOrderPaise': 15000,
              'deliveryFeePaise': 3000,
              'freeDeliveryAbovePaise': 30000,
              'minTurnaroundHours': 48,
              'bookingCutoffMinutes': 60,
              'maxAdvanceDays': 7,
              'dispatchLeadMinutes': 30,
              'dispatchBatchSize': 3,
              'offerTimeoutSeconds': 60,
              'dispatchRetryMinutes': 5,
              'driverMaxActiveLegs': 4,
              'driverLocationMaxAgeMinutes': 15,
              'supportPhone': '+919000000001',
              'supportEmail': 'support@irondost.in',
              'serviceCenterLatitude': 17.4126,
              'serviceCenterLongitude': 78.4482,
              'serviceRadiusKm': 10,
              'servicePincodes': const <String>['500034'],
              'pickupCapacityPerSlot': 20,
              'expressEnabled': true,
              'expressTurnaroundHours': 24,
              'expressSurchargePercent': 50,
              'expressMinFeePaise': 5000,
              'cashSoftCapPaise': 500000,
              'dispatchMode': 'MANUAL',
              'singlePartnerId': null,
              'orderEmailEnabled': false,
              'orderEmailRecipients': const <String>[],
              'orderEmailSubject': 'New IronDost order',
              'orderEmailConfigured': false,
              'updatedAt': '2026-12-01T00:00:00.000Z',
            });
          }
          if (path == '/v1/admin/catalog/categories' &&
              options.method == 'POST') {
            createdCategoryBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            final created = _categoryJson(
              id: 'cat-wash',
              name: createdCategoryBody!['name']! as String,
              slug: createdCategoryBody!['slug']! as String,
              sortOrder:
                  (createdCategoryBody!['sortOrder'] as num?)?.toInt() ?? 2,
              isActive: createdCategoryBody!['isActive'] as bool? ?? true,
              turnaroundHours:
                  (createdCategoryBody!['turnaroundHours'] as num?)?.toInt() ??
                  48,
              customTurnaroundHours:
                  (createdCategoryBody!['turnaroundHours'] as num?)?.toInt(),
              expressAllowed:
                  createdCategoryBody!['expressAllowed'] as bool? ?? false,
            );
            categories.add(created);
            return FakeHttpClientAdapter.json(created, statusCode: 201);
          }
          if (path == '/v1/admin/catalog/items' && options.method == 'POST') {
            createdItemBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            final catId = createdItemBody!['categoryId']! as String;
            final created = _itemJson(
              id: 'item-kurta',
              categoryId: catId,
              name: createdItemBody!['name']! as String,
              description: createdItemBody!['description'] as String?,
              unit: (createdItemBody!['unit'] as String?) ?? 'PIECE',
              pricePaise: (createdItemBody!['pricePaise']! as num).toInt(),
              offerPricePaise: (createdItemBody!['offerPricePaise'] as num?)
                  ?.toInt(),
              imageUrl: createdItemBody!['imageUrl'] as String?,
              sortOrder: (createdItemBody!['sortOrder'] as num?)?.toInt() ?? 1,
              isActive: createdItemBody!['isActive'] as bool? ?? true,
            );
            final cat = categories.firstWhere((c) => c['id'] == catId);
            (cat['items']! as List<Map<String, Object?>>).add(created);
            return FakeHttpClientAdapter.json(created, statusCode: 201);
          }
          if (path.startsWith('/v1/admin/catalog/items/') &&
              options.method == 'PATCH') {
            final itemId = path.split('/').last;
            final body =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            patchedItemBodies.add(body);

            Map<String, Object?>? updated;
            for (final cat in categories) {
              final items = cat['items']! as List<Map<String, Object?>>;
              final idx = items.indexWhere((i) => i['id'] == itemId);
              if (idx >= 0) {
                final cur = Map<String, Object?>.of(items[idx]);
                for (final entry in body.entries) {
                  cur[entry.key] = entry.value;
                }
                cur['effectivePricePaise'] =
                    cur['offerPricePaise'] ?? cur['pricePaise'];
                items[idx] = cur;
                updated = cur;
                break;
              }
            }
            return FakeHttpClientAdapter.json(updated);
          }
          if (path.startsWith('/v1/admin/catalog/items/') &&
              options.method == 'DELETE') {
            final itemId = path.split('/').last;
            deletedItemIds.add(itemId);
            for (final cat in categories) {
              cat['items'] = List<Map<String, Object?>>.of(
                cat['items']! as List<Map<String, Object?>>,
              )..removeWhere((i) => i['id'] == itemId);
            }
            return FakeHttpClientAdapter.json(const <String, Object?>{
              'deleted': true,
            });
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: MoreSection.catalogue.path,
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

        // 1. Items are grouped inside their respective category card.
        final ironCard = find.byKey(
          const ValueKey<String>('catalogue-category-cat-iron'),
        );
        final dryCard = find.byKey(
          const ValueKey<String>('catalogue-category-cat-dry'),
        );
        expect(ironCard, findsOneWidget);
        expect(dryCard, findsOneWidget);
        expect(
          find.descendant(of: ironCard, matching: find.text('Cotton Shirt')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: ironCard, matching: find.text('Two-Piece Suit')),
          findsNothing,
        );
        expect(
          find.descendant(of: dryCard, matching: find.text('Two-Piece Suit')),
          findsOneWidget,
        );
        expect(find.text('₹15'), findsOneWidget);
        expect(find.text('₹299'), findsOneWidget);

        // 2. Add category auto-generates slug and posts CreateCategoryDto.
        await tester.tap(
          find.byKey(const ValueKey<String>('catalogue-add-category-button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('category-name-input')),
          'Wash & Fold',
        );
        await tester.pump();
        await tester.tap(
          find.byKey(const ValueKey<String>('category-save-button')),
        );
        await tester.pumpAndSettle();

        // Confirm customer-visible catalogue change.
        await tester.tap(
          find.byKey(const ValueKey<String>('catalogue-confirm-action-button')),
        );
        await tester.pumpAndSettle();

        expect(createdCategoryBody!['name'], 'Wash & Fold');
        expect(createdCategoryBody!['slug'], 'wash-and-fold');
        expect(find.text('Wash & Fold'), findsOneWidget);

        // 3. Add item converts ₹25.50 -> 2550 paise without floating-point error.
        ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
            .clearSnackBars();
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey<String>('catalogue-category-add-item-cat-iron'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('item-name-input')),
          'Silk Kurta',
        );
        await tester.tap(find.byKey(const ValueKey<String>('item-unit-PIECE')));
        await tester.pump();
        await tester.enterText(
          find.byKey(const ValueKey<String>('item-price-input')),
          '25.50',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('item-offer-price-input')),
          '19.99',
        );
        await tester.pump();

        final saveItemBtn = find.byKey(
          const ValueKey<String>('item-save-button'),
        );
        await tester.ensureVisible(saveItemBtn);
        await tester.tap(saveItemBtn);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('catalogue-confirm-action-button')),
        );
        await tester.pumpAndSettle();

        expect(createdItemBody!['categoryId'], 'cat-iron');
        expect(createdItemBody!['name'], 'Silk Kurta');
        expect(createdItemBody!['unit'], 'PIECE');
        expect(createdItemBody!['pricePaise'], 2550);
        expect(createdItemBody!['offerPricePaise'], 1999);
        expect(find.text('Silk Kurta'), findsOneWidget);

        // 4. Edit item sends updated paise body.
        ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
            .clearSnackBars();
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('catalogue-item-edit-item-shirt')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('item-price-input')),
          '18.75',
        );
        await tester.pump();

        await tester.ensureVisible(saveItemBtn);
        await tester.tap(saveItemBtn);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('catalogue-confirm-action-button')),
        );
        await tester.pumpAndSettle();

        expect(patchedItemBodies.last['pricePaise'], 1875);
        expect(find.text('₹18.75'), findsOneWidget);

        // 5. Active toggle sends ONLY {"isActive": false}.
        ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
            .clearSnackBars();
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('catalogue-item-active-item-suit')),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('catalogue-confirm-action-button')),
        );
        await tester.pumpAndSettle();

        expect(patchedItemBodies.last, <String, Object?>{'isActive': false});

        // 6. Delete requires a stronger confirm (Cancel does nothing; Confirm sends DELETE).
        ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
            .clearSnackBars();
        await tester.pumpAndSettle();

        final deleteKurtaBtn = find.byKey(
          const ValueKey<String>('catalogue-item-delete-item-kurta'),
        );
        await tester.ensureVisible(deleteKurtaBtn);
        await tester.tap(deleteKurtaBtn);
        await tester.pumpAndSettle();

        expect(deletedItemIds, isEmpty);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(deletedItemIds, isEmpty);

        await tester.tap(deleteKurtaBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('catalogue-delete-confirm-button')),
        );
        await tester.pumpAndSettle();

        expect(deletedItemIds, <String>['item-kurta']);
        expect(find.text('Silk Kurta'), findsNothing);
      },
    );
  });
}
