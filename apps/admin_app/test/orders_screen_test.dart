
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/design/widgets/error_state.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/features/realtime/realtime.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

/// Widget tests for the Orders tab (`/orders`).
///
/// Uses only pre-G35 imports so it compiles and executes RED on the pre-G35 codebase
/// (where `/orders` rendered the `"This screen is on its way"` placeholder).
void main() {
  group('OrdersScreen', () {
    testWidgets(
      'renders rows with order number, Express, customer, area, date/slot, status, due amount, and opens OrderDetailScreen on tap',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final order = testOrderJson(
          id: 'ord-501',
          orderNumber: 'ID00501',
          status: 'PENDING',
          isExpress: true,
          pickupDate: '2026-12-10',
          pickupSlot: 'MORNING',
          pickupSlotLabel: '07:00–11:00',
          pickupAddress: testAddressJson(area: 'Banjara Hills'),
          totalPaise: 24000,
          paidPaise: 0,
          amountDuePaise: 24000,
          customer: const <String, Object?>{
            'id': 'cust-501',
            'name': 'Kavitha Rao',
            'phone': '+919876500501',
          },
        );

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'items': <Map<String, Object?>>[order],
              'page': 1,
              'pageSize': 25,
              'total': 1,
            });
          }
          if (options.uri.path == '/v1/admin/orders/ord-501' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(order);
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: AdminRoutes.orders,
          auth: auth,
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              routerProvider.overrideWithValue(router),
              httpClientAdapterProvider.overrideWithValue(adapter),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('This screen is on its way. Use the web admin for now.'),
          findsNothing,
        );

        final row = find.byKey(const ValueKey<String>('orders-row-ord-501'));
        expect(row, findsOneWidget);
        expect(find.text('ID00501'), findsOneWidget);
        expect(find.text('Express'), findsWidgets);
        expect(find.text('Kavitha Rao'), findsOneWidget);
        expect(find.textContaining('Banjara Hills'), findsOneWidget);
        expect(find.textContaining('07:00–11:00'), findsOneWidget);
        expect(find.text('Awaiting pickup'), findsOneWidget);
        expect(find.textContaining('₹240 due'), findsOneWidget);

        await tester.tap(row);
        await tester.pumpAndSettle();

        expect(find.byType(OrderDetailScreen), findsOneWidget);
      },
    );

    testWidgets('search input is debounced before querying the API', (
      tester,
    ) async {
      final auth = FakeAuthRepository.signedIn();
      addTearDown(auth.dispose);

      final searches = <String?>[];
      final adapter = FakeHttpClientAdapter((options) {
        if (options.uri.path == '/v1/admin/orders') {
          searches.add(options.uri.queryParameters['search']);
          return FakeHttpClientAdapter.json(
            testOrderPageJson(const <Map<String, Object?>>[]),
          );
        }
        return FakeHttpClientAdapter.json(null, statusCode: 404);
      });

      final router = buildAdminRouter(
        initialLocation: AdminRoutes.orders,
        auth: auth,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            routerProvider.overrideWithValue(router),
            httpClientAdapterProvider.overrideWithValue(adapter),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(searches, <String?>[null]);

      final searchField = find.byKey(
        const ValueKey<String>('orders-search-input'),
      );
      expect(searchField, findsOneWidget);

      await tester.enterText(searchField, 'Pr');
      await tester.pump(const Duration(milliseconds: 120));
      // Still within 300ms debounce window — no intermediate API call.
      expect(searches, <String?>[null]);

      await tester.enterText(searchField, 'Priya');
      await tester.pump(const Duration(milliseconds: 120));
      expect(searches, <String?>[null]);

      await tester.pump(const Duration(milliseconds: 220));
      await tester.pumpAndSettle();

      expect(searches, <String?>[null, 'Priya']);
    });

    testWidgets('switching tabs and Today query links send matching queries', (
      tester,
    ) async {
      final auth = FakeAuthRepository.signedIn();
      addTearDown(auth.dispose);

      final adapter = FakeHttpClientAdapter((options) {
        if (options.uri.path == '/v1/admin/orders') {
          return FakeHttpClientAdapter.json(
            testOrderPageJson(const <Map<String, Object?>>[]),
          );
        }
        return FakeHttpClientAdapter.json(null, statusCode: 404);
      });

      final router = buildAdminRouter(
        initialLocation: '${AdminRoutes.orders}?refundDue=1',
        auth: auth,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            routerProvider.overrideWithValue(router),
            httpClientAdapterProvider.overrideWithValue(adapter),
          ],
        ),
      );
      await tester.pumpAndSettle();

      final firstReq = adapter.requests.singleWhere(
        (r) => r.uri.path == '/v1/admin/orders',
      );
      expect(firstReq.uri.queryParameters['refundDue'], 'true');
      expect(firstReq.uri.queryParametersAll['status'], isNull);

      // Tap "At workshop" tab -> clears refundDue and queries PICKED_UP + PROCESSING.
      adapter.requests.clear();
      final workshopTab = find.byKey(
        const ValueKey<String>('orders-tab-workshop'),
      );
      await tester.ensureVisible(workshopTab);
      await tester.tap(workshopTab);
      await tester.pumpAndSettle();

      final tabReq = adapter.requests.singleWhere(
        (r) => r.uri.path == '/v1/admin/orders',
      );
      expect(tabReq.uri.queryParameters['refundDue'], isNull);
      expect(tabReq.uri.queryParametersAll['status'], <String>[
        'PICKED_UP',
        'PROCESSING',
      ]);
    });

    testWidgets('paging loads the next page and appends items', (tester) async {
      final auth = FakeAuthRepository.signedIn();
      addTearDown(auth.dispose);

      final requestedPages = <String?>[];
      final adapter = FakeHttpClientAdapter((options) {
        if (options.uri.path == '/v1/admin/orders') {
          final page = options.uri.queryParameters['page'];
          requestedPages.add(page);
          if (page == '1') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'items': <Map<String, Object?>>[
                testOrderJson(id: 'ord-p1', orderNumber: 'ID00101'),
              ],
              'page': 1,
              'pageSize': 1,
              'total': 2,
            });
          }
          return FakeHttpClientAdapter.json(<String, Object?>{
            'items': <Map<String, Object?>>[
              testOrderJson(id: 'ord-p2', orderNumber: 'ID00102'),
            ],
            'page': 2,
            'pageSize': 1,
            'total': 2,
          });
        }
        return FakeHttpClientAdapter.json(null, statusCode: 404);
      });

      final router = buildAdminRouter(
        initialLocation: AdminRoutes.orders,
        auth: auth,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        buildAdminRoot(
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            routerProvider.overrideWithValue(router),
            httpClientAdapterProvider.overrideWithValue(adapter),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(requestedPages, <String?>['1']);
      expect(find.text('ID00101'), findsOneWidget);
      expect(find.text('ID00102'), findsNothing);

      final loadMore = find.byKey(const ValueKey<String>('orders-load-more'));
      await tester.ensureVisible(loadMore);
      await tester.tap(loadMore);
      await tester.pumpAndSettle();

      expect(requestedPages, <String?>['1', '2']);
      expect(find.text('ID00101'), findsOneWidget);
      expect(find.text('ID00102'), findsOneWidget);
    });

    testWidgets(
      'handles empty, error + Retry recovery, and live refresh on order.updated',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);
        final realtime = FakeRealtimeSource();

        var shouldFail = true;
        var includeLiveOrder = false;

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders') {
            if (shouldFail) {
              return FakeHttpClientAdapter.json(<String, Object?>{
                'statusCode': 503,
                'message': 'Unavailable',
              }, statusCode: 503);
            }
            return FakeHttpClientAdapter.json(<String, Object?>{
              'items': <Map<String, Object?>>[
                if (includeLiveOrder)
                  testOrderJson(
                    id: 'ord-live-901',
                    orderNumber: 'ID00901',
                    customer: const <String, Object?>{
                      'id': 'cust-901',
                      'name': 'Suresh Babu',
                      'phone': '+919876500901',
                    },
                  ),
              ],
              'page': 1,
              'pageSize': 25,
              'total': includeLiveOrder ? 1 : 0,
            });
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        final router = buildAdminRouter(
          initialLocation: AdminRoutes.orders,
          auth: auth,
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildAdminRoot(
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              routerProvider.overrideWithValue(router),
              httpClientAdapterProvider.overrideWithValue(adapter),
              realtimeSourceProvider.overrideWithValue(realtime),
            ],
          ),
        );
        await tester.pumpAndSettle();

        // 1. Error state + Retry recovery -> Empty state.
        expect(find.byType(ErrorState), findsOneWidget);
        shouldFail = false;
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();

        expect(find.byType(ErrorState), findsNothing);
        expect(find.text('No orders yet'), findsOneWidget);

        // 2. Live order.updated event refreshes list silently -> data state.
        includeLiveOrder = true;
        realtime.latestConnection.eventsController.add(
          const OrderUpdatedEvent(
            orderId: 'ord-live-901',
            orderNumber: 'ID00901',
            status: OrderStatus.pending,
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        expect(find.text('ID00901'), findsOneWidget);
        expect(find.text('Suresh Babu'), findsOneWidget);
      },
    );
  });
}
