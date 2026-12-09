import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/core/format.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/design/widgets/error_state.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/features/realtime/realtime.dart';
import 'package:irondost_admin/features/today/today_providers.dart';
import 'package:irondost_admin/l10n/l10n.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

bool _hasStatuses(RequestOptions options, List<String> expected) {
  final actual = options.uri.queryParametersAll['status'] ?? const <String>[];
  if (actual.length != expected.length) return false;
  for (var i = 0; i < expected.length; i++) {
    if (actual[i] != expected[i]) return false;
  }
  return true;
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  group('TodayRepository', () {
    test('uses Asia/Kolkata (IST) calendar date and queries exact section statuses in time order', () async {
      // 2026-12-09 20:00 UTC == 2026-12-10 01:30 IST (next day in India!).
      final fixedUtc = DateTime.utc(2026, 12, 9, 20, 0);

      final adapter = FakeHttpClientAdapter((options) {
        if (options.uri.path == '/v1/admin/dashboard') {
          return FakeHttpClientAdapter.json(
            testDashboardJson(openIssues: 1, refundsDue: 2),
          );
        }
        if (options.uri.path == '/v1/admin/orders') {
          if (_hasStatuses(options, <String>['PENDING', 'PICKUP_ASSIGNED'])) {
            return FakeHttpClientAdapter.json(
              testOrderPageJson(<Map<String, Object?>>[
                testOrderJson(
                  id: 'ord-evening-pickup',
                  orderNumber: '201',
                  status: 'PENDING',
                  pickupDate: '2026-12-10',
                  pickupSlot: 'EVENING',
                  pickupSlotLabel: '16:00–20:00',
                  customer: const <String, Object?>{
                    'id': 'c-1',
                    'name': 'Rohan Mehta',
                    'phone': '+919876500001',
                  },
                ),
              ]),
            );
          }
          if (_hasStatuses(options, <String>[
            'PICKED_UP',
            'PROCESSING',
            'READY_FOR_DELIVERY',
          ])) {
            return FakeHttpClientAdapter.json(
              testOrderPageJson(<Map<String, Object?>>[
                testOrderJson(
                  id: 'ord-workshop',
                  orderNumber: '202',
                  status: 'PROCESSING',
                  deliveryDate: '2026-12-11',
                ),
                // Ready and due out today: it belongs in Deliveries today only.
                testOrderJson(
                  id: 'ord-morning-delivery',
                  orderNumber: '203',
                  status: 'READY_FOR_DELIVERY',
                  deliveryDate: '2026-12-10',
                ),
              ]),
            );
          }
          if (_hasStatuses(options, <String>[
            'READY_FOR_DELIVERY',
            'DELIVERY_ASSIGNED',
            'OUT_FOR_DELIVERY',
          ])) {
            return FakeHttpClientAdapter.json(
              testOrderPageJson(<Map<String, Object?>>[
                testOrderJson(
                  id: 'ord-morning-delivery',
                  orderNumber: '203',
                  status: 'READY_FOR_DELIVERY',
                  deliveryDate: '2026-12-10',
                  deliverySlot: 'MORNING',
                  deliverySlotLabel: '07:00–11:00',
                  customer: const <String, Object?>{
                    'id': 'c-2',
                    'name': 'Meera Iyer',
                    'phone': '+919876500002',
                  },
                ),
              ]),
            );
          }
        }
        return FakeHttpClientAdapter.json(null, statusCode: 404);
      });

      final auth = FakeAuthRepository.signedIn();
      addTearDown(auth.dispose);

      final container = ProviderContainer(
        retry: noAutomaticRetry,
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          httpClientAdapterProvider.overrideWithValue(adapter),
          istClockProvider.overrideWithValue(() => fixedUtc),
        ],
      );
      addTearDown(container.dispose);

      final board = await container.read(todayRepositoryProvider).fetchBoard();

      expect(board.today, '2026-12-10');
      expect(board.pickups, hasLength(1));
      expect(board.workshop.map((o) => o.id), <String>['ord-workshop']);
      expect(board.workshopCount, 1);
      expect(board.deliveries, hasLength(1));

      // Morning delivery (07:00–11:00) beats evening pickup (16:00–20:00) for Next up.
      expect(board.nextUp, isNotNull);
      expect(board.nextUp!.order.id, 'ord-morning-delivery');
      expect(board.nextUp!.isPickup, isFalse);

      final orderRequests = adapter.requests
          .where((r) => r.uri.path == '/v1/admin/orders')
          .toList();
      expect(orderRequests, hasLength(3));

      final pickupReq = orderRequests.singleWhere(
        (r) => _hasStatuses(r, <String>['PENDING', 'PICKUP_ASSIGNED']),
      );
      expect(pickupReq.uri.queryParameters['pickupFrom'], '2026-12-10');
      expect(pickupReq.uri.queryParameters['pickupTo'], '2026-12-10');
      expect(pickupReq.uri.queryParameters['excludeCancelled'], 'true');

      final workshopReq = orderRequests.singleWhere(
        (r) => _hasStatuses(r, <String>[
          'PICKED_UP',
          'PROCESSING',
          'READY_FOR_DELIVERY',
        ]),
      );
      expect(workshopReq.uri.queryParameters['pickupFrom'], isNull);
      expect(workshopReq.uri.queryParameters['deliveryFrom'], isNull);
      expect(workshopReq.uri.queryParameters['excludeCancelled'], 'true');

      final deliveryReq = orderRequests.singleWhere(
        (r) => _hasStatuses(r, <String>[
          'READY_FOR_DELIVERY',
          'DELIVERY_ASSIGNED',
          'OUT_FOR_DELIVERY',
        ]),
      );
      expect(deliveryReq.uri.queryParameters['deliveryFrom'], '2026-12-10');
      expect(deliveryReq.uri.queryParameters['deliveryTo'], '2026-12-10');
      expect(deliveryReq.uri.queryParameters['excludeCancelled'], 'true');
    });
  });

  group('TodayScreen widget states', () {
    testWidgets('shows loading skeleton while initial fetch is in flight', (
      tester,
    ) async {
      final gate = Completer<void>();
      final adapter = FakeHttpClientAdapter((options) async {
        await gate.future;
        if (options.uri.path == '/v1/admin/dashboard') {
          return FakeHttpClientAdapter.json(testDashboardJson());
        }
        return FakeHttpClientAdapter.json(
          testOrderPageJson(const <Map<String, Object?>>[]),
        );
      });

      final auth = FakeAuthRepository.signedIn();
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            httpClientAdapterProvider.overrideWithValue(adapter),
          ],
        ),
      );
      await tester.pump();

      expect(
        find.byKey(const ValueKey<String>('today-loading-skeleton')),
        findsOneWidget,
      );

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Nothing scheduled today'), findsOneWidget);
    });

    testWidgets('shows "Nothing scheduled today" when day is empty', (
      tester,
    ) async {
      final adapter = FakeHttpClientAdapter((options) {
        if (options.uri.path == '/v1/admin/dashboard') {
          return FakeHttpClientAdapter.json(testDashboardJson());
        }
        return FakeHttpClientAdapter.json(
          testOrderPageJson(const <Map<String, Object?>>[]),
        );
      });

      final auth = FakeAuthRepository.signedIn();
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            httpClientAdapterProvider.overrideWithValue(adapter),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nothing scheduled today'), findsOneWidget);
    });

    testWidgets(
      'shows ErrorState on failure and reloads when Retry is tapped',
      (tester) async {
        var shouldFail = true;
        final adapter = FakeHttpClientAdapter((options) {
          if (shouldFail) {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'statusCode': 503,
              'message': 'Service unavailable',
            }, statusCode: 503);
          }
          if (options.uri.path == '/v1/admin/dashboard') {
            return FakeHttpClientAdapter.json(testDashboardJson());
          }
          return FakeHttpClientAdapter.json(
            testOrderPageJson(const <Map<String, Object?>>[]),
          );
        });

        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              httpClientAdapterProvider.overrideWithValue(adapter),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ErrorState), findsOneWidget);
        expect(find.text(en.commonRetry), findsOneWidget);

        shouldFail = false;
        await tester.tap(find.text(en.commonRetry));
        await tester.pumpAndSettle();

        expect(find.text('Nothing scheduled today'), findsOneWidget);
      },
    );

    testWidgets(
      'renders Next up, Needs attention counts with filter link, and 3 sections with counts',
      (tester) async {
        final fixedNow = DateTime.utc(2026, 12, 9, 5, 0);
        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/dashboard') {
            return FakeHttpClientAdapter.json(
              testDashboardJson(
                openIssues: 2,
                pendingAdjustments: 1,
                refundsDue: 3,
                undeliveredAlerts: 4,
              ),
            );
          }
          if (options.uri.path == '/v1/admin/orders') {
            if (_hasStatuses(options, <String>['PENDING', 'PICKUP_ASSIGNED'])) {
              return FakeHttpClientAdapter.json(
                testOrderPageJson(<Map<String, Object?>>[
                  testOrderJson(
                    id: 'ord-p1',
                    orderNumber: '301',
                    status: 'PENDING',
                    pickupDate: '2026-12-09',
                    pickupSlot: 'MORNING',
                    pickupSlotLabel: '07:00–11:00',
                    pickupAddress: testAddressJson(area: 'Jubilee Hills'),
                    customer: const <String, Object?>{
                      'id': 'c-301',
                      'name': 'Ananya Reddy',
                      'phone': '+919876511111',
                    },
                  ),
                  testOrderJson(
                    id: 'ord-p2',
                    orderNumber: '302',
                    status: 'PICKUP_ASSIGNED',
                    pickupDate: '2026-12-09',
                    pickupSlot: 'EVENING',
                    pickupSlotLabel: '16:00–20:00',
                    pickupAddress: testAddressJson(area: 'Madhapur'),
                    customer: const <String, Object?>{
                      'id': 'c-302',
                      'name': 'Vikram Das',
                      'phone': '+919876522222',
                    },
                  ),
                ]),
              );
            }
            if (_hasStatuses(options, <String>[
              'PICKED_UP',
              'PROCESSING',
              'READY_FOR_DELIVERY',
            ])) {
              return FakeHttpClientAdapter.json(
                testOrderPageJson(<Map<String, Object?>>[
                  testOrderJson(
                    id: 'ord-w1',
                    orderNumber: '303',
                    status: 'PROCESSING',
                    deliveryAddress: testAddressJson(area: 'Kondapur'),
                    customer: const <String, Object?>{
                      'id': 'c-303',
                      'name': 'Sneha Kulkarni',
                      'phone': '+919876533333',
                    },
                  ),
                ]),
              );
            }
            if (_hasStatuses(options, <String>[
              'READY_FOR_DELIVERY',
              'DELIVERY_ASSIGNED',
              'OUT_FOR_DELIVERY',
            ])) {
              return FakeHttpClientAdapter.json(
                testOrderPageJson(<Map<String, Object?>>[
                  testOrderJson(
                    id: 'ord-d1',
                    orderNumber: '304',
                    status: 'OUT_FOR_DELIVERY',
                    deliveryDate: '2026-12-09',
                    deliverySlot: 'NOON',
                    deliverySlotLabel: '11:00–16:00',
                    deliveryAddress: testAddressJson(area: 'Gachibowli'),
                    customer: const <String, Object?>{
                      'id': 'c-304',
                      'name': 'Karthik Rao',
                      'phone': '+919876544444',
                    },
                  ),
                ]),
              );
            }
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);
        final router = buildAdminRouter(auth: auth);
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              routerProvider.overrideWithValue(router),
              httpClientAdapterProvider.overrideWithValue(adapter),
              istClockProvider.overrideWithValue(() => fixedNow),
            ],
          ),
        );
        await tester.pumpAndSettle();

        // Next up card leads with the earliest stop (07:00–11:00 pickup for Ananya Reddy).
        final nextUpCard = find.byKey(
          const ValueKey<String>('today-next-up-card'),
        );
        expect(nextUpCard, findsOneWidget);
        expect(
          find.descendant(of: nextUpCard, matching: find.text('Ananya Reddy')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: nextUpCard, matching: find.text('Jubilee Hills')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: nextUpCard, matching: find.text('07:00–11:00')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: nextUpCard,
            matching: find.text('Mark picked up'),
          ),
          findsOneWidget,
        );

        // Tapping "Mark picked up" opens the G34 preview sheet and sends NO POST request.
        final requestsBeforeTap = adapter.requests.length;
        await tester.tap(
          find.descendant(
            of: nextUpCard,
            matching: find.text('Mark picked up'),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Pickup with photos comes in the next update'),
          findsOneWidget,
        );
        expect(adapter.requests.length, requestsBeforeTap);
        await tester.tap(find.text(en.commonClose));
        await tester.pumpAndSettle();

        // Needs attention strip displays counts.
        expect(find.text(en.todayAttentionOpenIssues), findsOneWidget);
        expect(find.text(en.todayAttentionPriceApproval), findsOneWidget);
        expect(find.text(en.todayAttentionRefundsDue), findsOneWidget);
        expect(find.text(en.todayAttentionUndeliveredAlerts), findsOneWidget);

        // Sections and counts.
        expect(
          find.byKey(const ValueKey<String>('today-section-pickups-count-2')),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.text(en.todaySectionDeliveries),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('today-section-workshop-count-1')),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('today-section-deliveries-count-1'),
          ),
          findsOneWidget,
        );
        expect(find.text('304'), findsOneWidget);
        expect(find.text('Karthik Rao'), findsOneWidget);

        // Scroll back up and tap "Refunds due" in Needs attention -> routes to /orders?refundDue=1.
        await tester.scrollUntilVisible(
          find.text(en.todayAttentionRefundsDue),
          -250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(en.todayAttentionRefundsDue));
        await tester.pumpAndSettle();

        expect(find.byType(OrdersScreen), findsOneWidget);
        expect(router.state.uri.path, AdminRoutes.orders);
        expect(router.state.uri.queryParameters['refundDue'], '1');
      },
    );

    testWidgets(
      'refetches silently without full-screen flicker when order.updated arrives',
      (tester) async {
        var wave = 1;
        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/dashboard') {
            return FakeHttpClientAdapter.json(testDashboardJson());
          }
          if (options.uri.path == '/v1/admin/orders' &&
              _hasStatuses(options, <String>['PENDING', 'PICKUP_ASSIGNED'])) {
            return FakeHttpClientAdapter.json(
              testOrderPageJson(<Map<String, Object?>>[
                testOrderJson(
                  id: 'ord-1',
                  orderNumber: '401',
                  customer: const <String, Object?>{
                    'id': 'c-1',
                    'name': 'First Customer',
                    'phone': '+919876500111',
                  },
                ),
                if (wave >= 2)
                  testOrderJson(
                    id: 'ord-2',
                    orderNumber: '402',
                    customer: const <String, Object?>{
                      'id': 'c-2',
                      'name': 'Live Added Customer',
                      'phone': '+919876500222',
                    },
                  ),
              ]),
            );
          }
          return FakeHttpClientAdapter.json(
            testOrderPageJson(const <Map<String, Object?>>[]),
          );
        });

        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);
        final realtime = FakeRealtimeSource();

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              httpClientAdapterProvider.overrideWithValue(adapter),
              realtimeSourceProvider.overrideWithValue(realtime),
              todayRealtimeDebounceProvider.overrideWithValue(
                const Duration(milliseconds: 150),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('First Customer'), findsWidgets);
        expect(find.text('Live Added Customer'), findsNothing);

        wave = 2;
        realtime.latestConnection.eventsController.add(
          const OrderUpdatedEvent(
            orderId: 'ord-2',
            orderNumber: '402',
            status: OrderStatus.pending,
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        // Debouncing: no full-screen skeleton flicker while waiting or refreshing.
        expect(
          find.byKey(const ValueKey<String>('today-loading-skeleton')),
          findsNothing,
        );
        expect(find.text('First Customer'), findsWidgets);

        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();

        expect(find.text('Live Added Customer'), findsWidgets);
      },
    );
  });
}
