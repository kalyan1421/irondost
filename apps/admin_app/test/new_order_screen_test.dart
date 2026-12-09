import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

Map<String, Object?> _publicConfigJson() {
  return <String, Object?>{
    'appName': 'IronDost',
    'supportPhone': '+919876543210',
    'supportEmail': 'help@irondost.in',
    'minOrderPaise': 10000,
    'deliveryFeePaise': 4000,
    'freeDeliveryAbovePaise': 30000,
    'minTurnaroundHours': 24,
    'maxAdvanceDays': 7,
    'expressEnabled': true,
    'expressTurnaroundHours': 12,
    'expressSurchargePercent': 50,
    'expressMinFeePaise': 5000,
    'slots': const <Map<String, Object?>>[
      <String, Object?>{
        'slot': 'MORNING',
        'label': '07:00–11:00',
        'startsAt': '2026-12-10T01:30:00.000Z',
        'endsAt': '2026-12-10T05:30:00.000Z',
        'startHour': 7,
        'endHour': 11,
      },
      <String, Object?>{
        'slot': 'EVENING',
        'label': '16:00–20:00',
        'startsAt': '2026-12-10T01:30:00.000Z',
        'endsAt': '2026-12-10T05:30:00.000Z',
        'startHour': 16,
        'endHour': 20,
      },
    ],
  };
}

List<Map<String, Object?>> _catalogJson() {
  return <Map<String, Object?>>[
    <String, Object?>{
      'id': 'cat-1',
      'name': 'Daily Wear',
      'slug': 'daily-wear',
      'imageUrl': null,
      'sortOrder': 1,
      'isActive': true,
      'turnaroundHours': 24,
      'customTurnaroundHours': null,
      'expressAllowed': true,
      'items': const <Map<String, Object?>>[
        <String, Object?>{
          'id': 'cat-shirt',
          'categoryId': 'cat-1',
          'name': 'Cotton Shirt',
          'description': 'Steam press',
          'unit': 'PIECE',
          'pricePaise': 5000,
          'offerPricePaise': null,
          'effectivePricePaise': 5000,
          'imageUrl': null,
          'sortOrder': 1,
          'isActive': true,
        },
      ],
    },
  ];
}

/// Widget tests for `NewOrderScreen` (`/new` and `/new-order` stepper).
///
/// Uses only pre-G35 imports so it compiles and executes RED on the pre-G35 codebase.
void main() {
  group('NewOrderScreen stepper', () {
    testWidgets(
      'validates each step, creates customer (+91) & outside-area address, displays quote with travel + express, and validates full-slot override',
      (tester) async {
        tester.view
          ..physicalSize = const Size(420 * 3, 920 * 3)
          ..devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);

        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        Map<String, Object?>? createdCustomerBody;
        Map<String, Object?>? createdAddressBody;
        Map<String, Object?>? lastQuoteBody;
        final savedAddresses = <Map<String, Object?>>[];

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/dashboard') {
            return FakeHttpClientAdapter.json(testDashboardJson());
          }
          if (path == '/v1/admin/orders' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderPageJson(const <Map<String, Object?>>[]),
            );
          }
          if (path == '/v1/admin/customers' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'items': <Map<String, Object?>>[
                <String, Object?>{
                  'id': 'cust-inactive',
                  'phone': '+919876509999',
                  'phoneVerified': true,
                  'name': 'Suresh Inactive',
                  'email': null,
                  'role': 'CUSTOMER',
                  'isActive': false,
                  'isProfileComplete': true,
                  'offersPush': false,
                  'createdAt': '2026-01-01T00:00:00.000Z',
                  'orderCount': 2,
                  'lastOrderAt': null,
                },
              ],
              'page': 1,
              'pageSize': 10,
              'total': 1,
            });
          }
          if (path == '/v1/admin/customers' && options.method == 'POST') {
            createdCustomerBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            return FakeHttpClientAdapter.json(<String, Object?>{
              'id': 'cust-new',
              'phone': createdCustomerBody!['phone'],
              'phoneVerified': false,
              'name': createdCustomerBody!['name'],
              'email': createdCustomerBody!['email'],
              'role': 'CUSTOMER',
              'isActive': true,
              'isProfileComplete': true,
              'offersPush': true,
              'createdAt': '2026-12-09T05:00:00.000Z',
            }, statusCode: 201);
          }
          if (path == '/v1/admin/customers/cust-new/addresses' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(savedAddresses);
          }
          if (path == '/v1/admin/customers/cust-new/addresses' &&
              options.method == 'POST') {
            createdAddressBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            final addr = <String, Object?>{
              'id': 'addr-outside-1',
              'label': createdAddressBody!['label'] ?? 'Home',
              'houseNo': createdAddressBody!['houseNo'],
              'building': createdAddressBody!['building'],
              'street': createdAddressBody!['street'],
              'area': createdAddressBody!['area'],
              'landmark': createdAddressBody!['landmark'],
              'city': createdAddressBody!['city'],
              'state': createdAddressBody!['state'],
              'pincode': createdAddressBody!['pincode'],
              'latitude': null,
              'longitude': null,
              'isPrimary': true,
              'formatted':
                  '${createdAddressBody!['houseNo']}, ${createdAddressBody!['street']}, ${createdAddressBody!['city']} ${createdAddressBody!['pincode']}',
              'serviceable': false,
              'notServiceableReason': 'PINCODE_NOT_SERVED',
            };
            savedAddresses.add(addr);
            return FakeHttpClientAdapter.json(addr, statusCode: 201);
          }
          if (path == '/v1/admin/settings/check-address' &&
              options.method == 'POST') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'served': false,
              'reason': 'PINCODE_NOT_SERVED',
              'distanceKm': 11.4,
              'verified': false,
            });
          }
          if (path == '/v1/config') {
            return FakeHttpClientAdapter.json(_publicConfigJson());
          }
          if (path == '/v1/admin/catalog') {
            return FakeHttpClientAdapter.json(_catalogJson());
          }
          if (path == '/v1/admin/orders/quote/cust-new' &&
              options.method == 'POST') {
            lastQuoteBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            final isExpress = lastQuoteBody!['express'] == true;
            final expressFee = isExpress ? 5000 : 0;
            return FakeHttpClientAdapter.json(<String, Object?>{
              'lines': const <Map<String, Object?>>[
                <String, Object?>{
                  'catalogItemId': 'cat-shirt',
                  'name': 'Cotton Shirt',
                  'unit': 'PIECE',
                  'unitPricePaise': 5000,
                  'quantity': 2,
                  'lineTotalPaise': 10000,
                },
              ],
              'subtotalPaise': 10000,
              'discountPaise': 0,
              'deliveryFeePaise': 4000,
              'expressFeePaise': expressFee,
              'expressAvailable': true,
              'totalPaise': 14000 + expressFee,
              'freeTravelShortfallPaise': 20000,
              'promoCode': null,
              'promoError': null,
              'promoShortfallPaise': null,
              'minOrderShortfallPaise': null,
              'canPlaceOrder': true,
              'referralApplied': false,
              'referralError': null,
            });
          }
          if (path == '/v1/schedule/pickup-slots') {
            return FakeHttpClientAdapter.json(const <Map<String, Object?>>[
              <String, Object?>{
                'date': '2026-12-10',
                'slot': 'MORNING',
                'label': '07:00–11:00',
                'startsAt': '2026-12-10T01:30:00.000Z',
                'endsAt': '2026-12-10T05:30:00.000Z',
                'available': false,
                'reason': 'FULL',
              },
              <String, Object?>{
                'date': '2026-12-10',
                'slot': 'EVENING',
                'label': '16:00–20:00',
                'startsAt': '2026-12-10T01:30:00.000Z',
                'endsAt': '2026-12-10T05:30:00.000Z',
                'available': true,
              },
            ]);
          }
          if (path == '/v1/schedule/delivery-slots') {
            return FakeHttpClientAdapter.json(const <Map<String, Object?>>[
              <String, Object?>{
                'date': '2026-12-11',
                'slot': 'EVENING',
                'label': '16:00–20:00',
                'startsAt': '2026-12-10T01:30:00.000Z',
                'endsAt': '2026-12-10T05:30:00.000Z',
                'available': true,
              },
            ]);
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: '/new-order',
          auth: auth,
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              httpClientAdapterProvider.overrideWithValue(adapter),
              routerProvider.overrideWithValue(router),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(NewOrderScreen), findsOneWidget);

        Finder nextButton() =>
            find.byKey(const ValueKey<String>('new-order-next-button'));

        // Step 1: Next disabled until active customer is picked.
        expect(tester.widget<FilledButton>(nextButton()).onPressed, isNull);

        await tester.enterText(
          find.byKey(const ValueKey<String>('new-order-customer-search')),
          'suresh',
        );
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey<String>('new-order-customer-cust-inactive'),
          ),
        );
        await tester.pump();
        // Inactive customer stays blocked.
        expect(tester.widget<FilledButton>(nextButton()).onPressed, isNull);

        // Create a new customer with +91 validation.
        await tester.tap(
          find.byKey(const ValueKey<String>('new-order-add-customer-button')),
        );
        await tester.pumpAndSettle();

        final saveCustBtn = find.byKey(
          const ValueKey<String>('new-customer-save-button'),
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('new-customer-phone-input')),
          '12345',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('new-customer-name-input')),
          'Ramesh Rao',
        );
        await tester.pump();
        expect(tester.widget<FilledButton>(saveCustBtn).onPressed, isNull);

        await tester.enterText(
          find.byKey(const ValueKey<String>('new-customer-phone-input')),
          '98765 11223',
        );
        await tester.pump();
        expect(tester.widget<FilledButton>(saveCustBtn).onPressed, isNotNull);

        await tester.tap(saveCustBtn);
        await tester.pumpAndSettle();

        expect(createdCustomerBody, <String, Object?>{
          'phone': '+919876511223',
          'name': 'Ramesh Rao',
        });
        expect(tester.widget<FilledButton>(nextButton()).onPressed, isNotNull);

        // Advance to Step 2 (Address).
        await tester.tap(nextButton());
        await tester.pumpAndSettle();
        expect(tester.widget<FilledButton>(nextButton()).onPressed, isNull);

        await tester.tap(
          find.byKey(const ValueKey<String>('new-order-add-address-button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('new-address-house-input')),
          'Plot 14',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('new-address-street-input')),
          'Lane 3',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('new-address-pincode-input')),
          '50008',
        );
        await tester.pump();

        final saveAddrBtn = find.byKey(
          const ValueKey<String>('new-address-save-button'),
        );
        expect(tester.widget<FilledButton>(saveAddrBtn).onPressed, isNull);

        await tester.enterText(
          find.byKey(const ValueKey<String>('new-address-pincode-input')),
          '500099',
        );
        await tester.pump();
        expect(tester.widget<FilledButton>(saveAddrBtn).onPressed, isNotNull);

        await tester.tap(saveAddrBtn);
        await tester.pumpAndSettle();

        expect(createdAddressBody!['pincode'], '500099');
        // Outside service area -> requires >= 5 char override reason.
        expect(tester.widget<FilledButton>(nextButton()).onPressed, isNull);

        final outsideReasonInput = find.byKey(
          const ValueKey<String>('new-order-outside-reason-input'),
        );
        await tester.enterText(outsideReasonInput, 'ab');
        await tester.pump();
        expect(tester.widget<FilledButton>(nextButton()).onPressed, isNull);

        await tester.enterText(
          outsideReasonInput,
          'Regular customer near border',
        );
        await tester.pump();
        expect(tester.widget<FilledButton>(nextButton()).onPressed, isNotNull);

        // Advance to Step 3 (Items & Quote).
        await tester.tap(nextButton());
        await tester.pumpAndSettle();
        expect(tester.widget<FilledButton>(nextButton()).onPressed, isNull);

        final incShirt = find.byKey(
          const ValueKey<String>('new-order-item-inc-cat-shirt'),
        );
        await tester.tap(incShirt);
        await tester.pump();
        await tester.tap(incShirt);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('new-order-express-switch')),
        );
        await tester.pumpAndSettle();

        expect(lastQuoteBody!['express'], isTrue);
        final quoteCard = find.byKey(
          const ValueKey<String>('new-order-quote-card'),
        );
        expect(quoteCard, findsOneWidget);
        expect(
          find.descendant(of: quoteCard, matching: find.text('₹100')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: quoteCard, matching: find.text('₹40')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: quoteCard, matching: find.text('₹50')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: quoteCard, matching: find.text('₹190')),
          findsOneWidget,
        );
        expect(tester.widget<FilledButton>(nextButton()).onPressed, isNotNull);

        // Advance to Step 4 (Slots).
        await tester.tap(nextButton());
        await tester.pumpAndSettle();
        expect(tester.widget<FilledButton>(nextButton()).onPressed, isNull);

        await tester.tap(
          find.byKey(
            const ValueKey<String>('new-order-capacity-override-switch'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey<String>(
              'new-order-pickup-slot-2026-12-10-MORNING',
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey<String>(
              'new-order-delivery-slot-2026-12-11-EVENING',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Still blocked until capacity override reason >= 5 chars.
        expect(tester.widget<FilledButton>(nextButton()).onPressed, isNull);

        await tester.enterText(
          find.byKey(const ValueKey<String>('new-order-capacity-reason-input')),
          'VIP urgent pickup',
        );
        await tester.pump();
        expect(tester.widget<FilledButton>(nextButton()).onPressed, isNotNull);

        // Advance to Step 5 (Review).
        await tester.tap(nextButton());
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('new-order-place-button')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '409 DUES_OUTSTANDING reveals override + required reason, rotates Idempotency-Key, sends ignoreDues: true with the reason, and opens OrderDetailScreen',
      (tester) async {
        tester.view
          ..physicalSize = const Size(420 * 3, 920 * 3)
          ..devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);

        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final placeBodies = <Map<String, Object?>>[];
        final idempotencyKeys = <String?>[];

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/dashboard') {
            return FakeHttpClientAdapter.json(testDashboardJson());
          }
          if (path == '/v1/admin/orders' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderPageJson(const <Map<String, Object?>>[]),
            );
          }
          if (path == '/v1/admin/customers' && options.method == 'GET') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'items': <Map<String, Object?>>[
                <String, Object?>{
                  'id': 'cust-dues',
                  'phone': '+919876501234',
                  'phoneVerified': true,
                  'name': 'Priya Nair',
                  'email': 'priya@example.com',
                  'role': 'CUSTOMER',
                  'isActive': true,
                  'isProfileComplete': true,
                  'offersPush': true,
                  'createdAt': '2026-01-01T00:00:00.000Z',
                  'orderCount': 4,
                  'lastOrderAt': '2026-12-01T00:00:00.000Z',
                },
              ],
              'page': 1,
              'pageSize': 10,
              'total': 1,
            });
          }
          if (path == '/v1/admin/customers/cust-dues/addresses' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(<Map<String, Object?>>[
              <String, Object?>{
                'id': 'addr-1',
                'label': 'Home',
                'houseNo': 'Flat 302',
                'building': 'Palm Residency',
                'street': 'Road No 12',
                'area': 'Banjara Hills',
                'landmark': 'Near City Center Mall',
                'city': 'Hyderabad',
                'state': 'Telangana',
                'pincode': '500034',
                'latitude': 17.4126,
                'longitude': 78.4482,
                'isPrimary': true,
                'formatted':
                    'Flat 302, Road No 12, Banjara Hills, Hyderabad 500034',
                'serviceable': true,
                'notServiceableReason': null,
              },
            ]);
          }
          if (path == '/v1/admin/settings/check-address' &&
              options.method == 'POST') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'served': true,
              'reason': null,
              'distanceKm': 2.1,
              'verified': true,
            });
          }
          if (path == '/v1/config') {
            return FakeHttpClientAdapter.json(_publicConfigJson());
          }
          if (path == '/v1/admin/catalog') {
            return FakeHttpClientAdapter.json(_catalogJson());
          }
          if (path == '/v1/admin/orders/quote/cust-dues' &&
              options.method == 'POST') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'lines': const <Map<String, Object?>>[
                <String, Object?>{
                  'catalogItemId': 'cat-shirt',
                  'name': 'Cotton Shirt',
                  'unit': 'PIECE',
                  'unitPricePaise': 5000,
                  'quantity': 3,
                  'lineTotalPaise': 15000,
                },
              ],
              'subtotalPaise': 15000,
              'discountPaise': 0,
              'deliveryFeePaise': 4000,
              'expressFeePaise': 0,
              'expressAvailable': true,
              'totalPaise': 19000,
              'freeTravelShortfallPaise': 15000,
              'promoCode': null,
              'promoError': null,
              'promoShortfallPaise': null,
              'minOrderShortfallPaise': null,
              'canPlaceOrder': true,
              'referralApplied': false,
              'referralError': null,
            });
          }
          if (path == '/v1/schedule/pickup-slots') {
            return FakeHttpClientAdapter.json(const <Map<String, Object?>>[
              <String, Object?>{
                'date': '2026-12-10',
                'slot': 'MORNING',
                'label': '07:00–11:00',
                'startsAt': '2026-12-10T01:30:00.000Z',
                'endsAt': '2026-12-10T05:30:00.000Z',
                'available': true,
              },
            ]);
          }
          if (path == '/v1/schedule/delivery-slots') {
            return FakeHttpClientAdapter.json(const <Map<String, Object?>>[
              <String, Object?>{
                'date': '2026-12-11',
                'slot': 'EVENING',
                'label': '16:00–20:00',
                'startsAt': '2026-12-10T01:30:00.000Z',
                'endsAt': '2026-12-10T05:30:00.000Z',
                'available': true,
              },
            ]);
          }
          if (path == '/v1/admin/orders' && options.method == 'POST') {
            final body =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            placeBodies.add(body);
            idempotencyKeys.add(
              (options.headers['Idempotency-Key'] ??
                      options.headers['idempotency-key'])
                  ?.toString(),
            );
            if (body['ignoreDues'] != true) {
              return FakeHttpClientAdapter.json(<String, Object?>{
                'statusCode': 409,
                'code': 'DUES_OUTSTANDING',
                'message':
                    'Please pay ₹180 for order ID00400 before booking a new pickup.',
              }, statusCode: 409);
            }
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-created-901',
                orderNumber: 'ID00901',
                status: 'PENDING',
                source: 'ADMIN',
                subtotalPaise: 15000,
                deliveryFeePaise: 4000,
                totalPaise: 19000,
                amountDuePaise: 19000,
                instructions: body['instructions'] as String?,
                careNote: body['careNote'] as String?,
              ),
              statusCode: 201,
            );
          }
          if (path == '/v1/admin/orders/ord-created-901' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-created-901',
                orderNumber: 'ID00901',
                status: 'PENDING',
                source: 'ADMIN',
                subtotalPaise: 15000,
                deliveryFeePaise: 4000,
                totalPaise: 19000,
                amountDuePaise: 19000,
                instructions: 'Ring bell twice',
                careNote: 'Check collar stain',
              ),
            );
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: AdminRoutes.newOrder,
          auth: auth,
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              httpClientAdapterProvider.overrideWithValue(adapter),
              routerProvider.overrideWithValue(router),
            ],
          ),
        );
        await tester.pumpAndSettle();

        Finder nextButton() =>
            find.byKey(const ValueKey<String>('new-order-next-button'));

        // Step 1: search & select Priya Nair.
        await tester.enterText(
          find.byKey(const ValueKey<String>('new-order-customer-search')),
          '98765',
        );
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('new-order-customer-cust-dues')),
        );
        await tester.pump();
        await tester.tap(nextButton());
        await tester.pumpAndSettle();

        // Step 2: primary address auto-selected & inside area -> Next.
        expect(tester.widget<FilledButton>(nextButton()).onPressed, isNotNull);
        await tester.tap(nextButton());
        await tester.pumpAndSettle();

        // Step 3: add 3 shirts -> Next.
        final incShirt = find.byKey(
          const ValueKey<String>('new-order-item-inc-cat-shirt'),
        );
        await tester.tap(incShirt);
        await tester.pump();
        await tester.tap(incShirt);
        await tester.pump();
        await tester.tap(incShirt);
        await tester.pumpAndSettle();
        await tester.tap(nextButton());
        await tester.pumpAndSettle();

        // Step 4: pick pickup & delivery slots -> Next.
        await tester.tap(
          find.byKey(
            const ValueKey<String>(
              'new-order-pickup-slot-2026-12-10-MORNING',
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(
            const ValueKey<String>(
              'new-order-delivery-slot-2026-12-11-EVENING',
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(nextButton());
        await tester.pumpAndSettle();

        // Step 5: enter notes and attempt Place order -> 409 DUES_OUTSTANDING.
        await tester.enterText(
          find.byKey(const ValueKey<String>('new-order-instructions-input')),
          'Ring bell twice',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('new-order-care-note-input')),
          'Check collar stain',
        );
        await tester.pump();

        final placeButton = find.byKey(
          const ValueKey<String>('new-order-place-button'),
        );
        await tester.tap(placeButton);
        await tester.pumpAndSettle();

        expect(placeBodies, hasLength(1));
        expect(placeBodies.first.containsKey('ignoreDues'), isFalse);

        // Dues warning card appears and blocks placing until override + reason >= 3 chars.
        expect(
          find.byKey(const ValueKey<String>('new-order-dues-warning-card')),
          findsOneWidget,
        );
        expect(
          find.text(
            'Please pay ₹180 for order ID00400 before booking a new pickup.',
          ),
          findsOneWidget,
        );
        expect(tester.widget<FilledButton>(placeButton).onPressed, isNull);

        final overrideSwitch = find.byKey(
          const ValueKey<String>('new-order-dues-override-switch'),
        );
        await tester.ensureVisible(overrideSwitch);
        await tester.tap(overrideSwitch);
        await tester.pump();
        expect(tester.widget<FilledButton>(placeButton).onPressed, isNull);

        final duesReasonInput = find.byKey(
          const ValueKey<String>('new-order-dues-reason-input'),
        );
        await tester.ensureVisible(duesReasonInput);
        await tester.enterText(duesReasonInput, 'ok');
        await tester.pump();
        expect(tester.widget<FilledButton>(placeButton).onPressed, isNull);

        await tester.enterText(
          duesReasonInput,
          'Spoke to customer, collecting cash at pickup',
        );
        await tester.pump();
        expect(tester.widget<FilledButton>(placeButton).onPressed, isNotNull);

        await tester.tap(placeButton);
        await tester.pumpAndSettle();

        expect(placeBodies, hasLength(2));
        expect(idempotencyKeys[0], isNotNull);
        expect(idempotencyKeys[1], isNotNull);
        expect(idempotencyKeys[1], isNot(equals(idempotencyKeys[0])));
        expect(placeBodies[1], <String, Object?>{
          'items': const <Map<String, Object?>>[
            <String, Object?>{'catalogItemId': 'cat-shirt', 'quantity': 3},
          ],
          'express': false,
          'pickupDate': '2026-12-10',
          'pickupSlot': 'MORNING',
          'deliveryDate': '2026-12-11',
          'deliverySlot': 'EVENING',
          'pickupAddressId': 'addr-1',
          'deliveryAddressId': 'addr-1',
          'paymentMethod': 'COD',
          'instructions': 'Ring bell twice',
          'careNote': 'Check collar stain',
          'customerId': 'cust-dues',
          'ignoreDues': true,
          'ignoreDuesReason': 'Spoke to customer, collecting cash at pickup',
        });

        //Navigates to OrderDetailScreen for the created order.
        expect(find.byType(OrderDetailScreen), findsOneWidget);
        expect(find.text('ID00901'), findsWidgets);
      },
    );
  });
}
