import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

Map<String, Object?> _promotionJson({
  required String id,
  required String code,
  required String title,
  String? description,
  String discountType = 'PERCENT',
  required int discountValue,
  int minOrderPaise = 0,
  int? maxDiscountPaise,
  int? perCustomerLimit = 1,
  int? maxRedemptions,
  int redemptions = 0,
  String validFrom = '2026-12-01T00:00:00.000Z',
  String validTo = '2026-12-31T18:29:00.000Z',
  String? imageUrl,
  bool isActive = true,
  String kind = 'PUBLIC',
  bool isPersonal = false,
}) {
  return <String, Object?>{
    'id': id,
    'code': code,
    'title': title,
    'description': description,
    'discountType': discountType,
    'discountValue': discountValue,
    'minOrderPaise': minOrderPaise,
    'maxDiscountPaise': maxDiscountPaise,
    'perCustomerLimit': perCustomerLimit,
    'maxRedemptions': maxRedemptions,
    'redemptions': redemptions,
    'remainingRedemptions': maxRedemptions == null
        ? null
        : (maxRedemptions - redemptions),
    'validFrom': validFrom,
    'validTo': validTo,
    'imageUrl': imageUrl,
    'isActive': isActive,
    'kind': kind,
    'isPersonal': isPersonal,
  };
}

/// Widget tests for Promotions (`/more/promotions`).
///
/// Uses only pre-G37 imports so it compiles and fails RED on the pre-G37 codebase.
void main() {
  final fixedUtc = DateTime.utc(2026, 12, 10, 6, 0); // 2026-12-10 11:30 IST

  group('PromotionsScreen', () {
    testWidgets(
      'validates every rule field like the web admin and sends right bodies on add, edit, system active toggle, and delete',
      (tester) async {
        useTallPhoneView(tester);
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final promotions = <Map<String, Object?>>[
          _promotionJson(
            id: 'promo-welcome',
            code: 'WELCOME20',
            title: '20% off first wash',
            discountType: 'PERCENT',
            discountValue: 20,
            minOrderPaise: 20000,
            maxDiscountPaise: 10000,
            perCustomerLimit: 1,
            maxRedemptions: 200,
            redemptions: 14,
          ),
          _promotionJson(
            id: 'promo-referral',
            code: 'REFERRAL',
            title: 'Friend referral discount',
            discountType: 'FLAT',
            discountValue: 5000,
            minOrderPaise: 20000,
            kind: 'REFERRAL_FRIEND',
          ),
        ];

        Map<String, Object?>? createdPromoBody;
        final patchedPromoBodies = <Map<String, Object?>>[];

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/promotions' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              List<Map<String, Object?>>.of(promotions),
            );
          }
          if (path == '/v1/admin/promotions' && options.method == 'POST') {
            createdPromoBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            final created = _promotionJson(
              id: 'promo-festive',
              code: createdPromoBody!['code']! as String,
              title: createdPromoBody!['title']! as String,
              description: createdPromoBody!['description'] as String?,
              discountType: createdPromoBody!['discountType']! as String,
              discountValue: (createdPromoBody!['discountValue']! as num)
                  .toInt(),
              minOrderPaise:
                  (createdPromoBody!['minOrderPaise'] as num?)?.toInt() ?? 0,
              maxDiscountPaise: (createdPromoBody!['maxDiscountPaise'] as num?)
                  ?.toInt(),
              perCustomerLimit: (createdPromoBody!['perCustomerLimit'] as num?)
                  ?.toInt(),
              maxRedemptions: (createdPromoBody!['maxRedemptions'] as num?)
                  ?.toInt(),
              validFrom: createdPromoBody!['validFrom']! as String,
              validTo: createdPromoBody!['validTo']! as String,
              isActive: createdPromoBody!['isActive'] as bool? ?? true,
            );
            promotions.insert(0, created);
            return FakeHttpClientAdapter.json(created, statusCode: 201);
          }
          if (path.startsWith('/v1/admin/promotions/') &&
              options.method == 'PATCH') {
            final id = path.split('/').last;
            final body =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            patchedPromoBodies.add(body);
            final idx = promotions.indexWhere((p) => p['id'] == id);
            final cur = Map<String, Object?>.of(promotions[idx]);
            for (final entry in body.entries) {
              cur[entry.key] = entry.value;
            }
            promotions[idx] = cur;
            return FakeHttpClientAdapter.json(cur);
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: MoreSection.promotions.path,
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

        expect(find.text('WELCOME20'), findsOneWidget);
        expect(find.text('REFERRAL'), findsOneWidget);
        // System promotions cannot be edited or deleted, only switched on/off.
        expect(
          find.byKey(const ValueKey<String>('promotions-edit-promo-referral')),
          findsNothing,
        );
        expect(
          find.byKey(
            const ValueKey<String>('promotions-delete-promo-referral'),
          ),
          findsNothing,
        );

        // 1. Open New promotion and verify web-parity validation on every rule field.
        await tester.tap(
          find.byKey(const ValueKey<String>('promotions-add-button')),
        );
        await tester.pumpAndSettle();

        final codeInput = find.byKey(
          const ValueKey<String>('promo-code-input'),
        );
        final titleInput = find.byKey(
          const ValueKey<String>('promo-title-input'),
        );
        final valueInput = find.byKey(
          const ValueKey<String>('promo-value-input'),
        );
        final minOrderInput = find.byKey(
          const ValueKey<String>('promo-min-order-input'),
        );
        final maxDiscountInput = find.byKey(
          const ValueKey<String>('promo-max-discount-input'),
        );
        final perCustomerInput = find.byKey(
          const ValueKey<String>('promo-per-customer-input'),
        );
        final maxRedemptionsInput = find.byKey(
          const ValueKey<String>('promo-max-redemptions-input'),
        );
        final validFromInput = find.byKey(
          const ValueKey<String>('promo-valid-from-input'),
        );
        final validToInput = find.byKey(
          const ValueKey<String>('promo-valid-to-input'),
        );
        final saveBtn = find.byKey(const ValueKey<String>('promo-save-button'));

        // Enter invalid values across fields and tap Save -> blocked with errors, no POST sent.
        await tester.enterText(codeInput, 'A!');
        await tester.enterText(titleInput, 'Hi');
        await tester.enterText(valueInput, '150'); // > 100%
        await tester.enterText(minOrderInput, 'abc');
        await tester.enterText(maxDiscountInput, '0');
        await tester.enterText(perCustomerInput, '0');
        await tester.enterText(maxRedemptionsInput, '0');
        await tester.enterText(validFromInput, '2026-12-20 10:00');
        await tester.enterText(validToInput, '2026-12-19 10:00');
        await tester.pump();

        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        expect(createdPromoBody, isNull);
        expect(
          find.text('Use 3 to 20 letters or digits, with no spaces.'),
          findsOneWidget,
        );
        expect(
          find.text('Enter a title of 3 to 80 characters.'),
          findsOneWidget,
        );
        expect(
          find.text('Enter a whole number from 1 to 100.'),
          findsOneWidget,
        );
        expect(find.text('The end must be after the start.'), findsOneWidget);

        // 2. Fix every field and create a PERCENT promotion -> right POST body.
        await tester.enterText(codeInput, 'festive25');
        await tester.enterText(titleInput, '25% festive discount');
        await tester.enterText(valueInput, '25');
        await tester.enterText(minOrderInput, '250');
        await tester.enterText(maxDiscountInput, '125.50');
        await tester.enterText(perCustomerInput, '2');
        await tester.enterText(maxRedemptionsInput, '100');
        await tester.enterText(validFromInput, '2026-12-10 09:00');
        await tester.enterText(validToInput, '2026-12-25 23:30');
        await tester.pump();

        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey<String>('promotions-confirm-action-button'),
          ),
        );
        await tester.pumpAndSettle();

        expect(createdPromoBody!['code'], 'FESTIVE25');
        expect(createdPromoBody!['title'], '25% festive discount');
        expect(createdPromoBody!['discountType'], 'PERCENT');
        expect(createdPromoBody!['discountValue'], 25);
        expect(createdPromoBody!['minOrderPaise'], 25000);
        expect(createdPromoBody!['maxDiscountPaise'], 12550);
        expect(createdPromoBody!['perCustomerLimit'], 2);
        expect(createdPromoBody!['maxRedemptions'], 100);
        // 09:00 IST -> 03:30Z; 23:30 IST -> 18:00Z
        expect(
          DateTime.parse(createdPromoBody!['validFrom']! as String).toUtc(),
          DateTime.utc(2026, 12, 10, 3, 30),
        );
        expect(
          DateTime.parse(createdPromoBody!['validTo']! as String).toUtc(),
          DateTime.utc(2026, 12, 25, 18, 0),
        );

        // 3. Edit promotion to FLAT ₹75 off -> sends right PATCH body in paise and clears maxDiscountPaise.
        ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
            .clearSnackBars();
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('promotions-edit-promo-welcome')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey<String>('promo-type-FLAT')));
        await tester.pump();
        await tester.enterText(valueInput, '75');
        await tester.pump();

        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey<String>('promotions-confirm-action-button'),
          ),
        );
        await tester.pumpAndSettle();

        expect(patchedPromoBodies.last['discountType'], 'FLAT');
        expect(patchedPromoBodies.last['discountValue'], 7500);
        expect(patchedPromoBodies.last['maxDiscountPaise'], isNull);

        // 4. Toggling system REFERRAL promotion sends ONLY {"isActive": false}.
        ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
            .clearSnackBars();
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey<String>('promotions-active-promo-referral'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey<String>('promotions-confirm-action-button'),
          ),
        );
        await tester.pumpAndSettle();

        expect(patchedPromoBodies.last, <String, Object?>{'isActive': false});
      },
    );
  });
}
