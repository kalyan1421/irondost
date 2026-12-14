import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/core/external_launcher.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/design/theme.dart';
import 'package:irondost_admin/design/widgets/error_state.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/features/order_detail/order_detail_screen.dart';
import 'package:irondost_admin/features/realtime/realtime.dart';
import 'package:irondost_admin/l10n/l10n.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

Widget _buildOrderDetailHarness({
  required String orderId,
  required AuthRepository auth,
  required FakeHttpClientAdapter adapter,
  ExternalUriLauncher? launcher,
  RealtimeSource? realtime,
}) {
  return ProviderScope(
    key: UniqueKey(),
    retry: noAutomaticRetry,
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      httpClientAdapterProvider.overrideWithValue(adapter),
      if (launcher != null)
        externalUriLauncherProvider.overrideWithValue(launcher),
      if (realtime != null) realtimeSourceProvider.overrideWithValue(realtime),
    ],
    child: MaterialApp(
      theme: buildTheme(Brightness.light),
      locale: englishLocale,
      supportedLocales: supportedAppLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: OrderDetailScreen(orderId: orderId),
    ),
  );
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  group('OrderDetailScreen next-step labels by status', () {
    final cases = <(String status, String? expectedLabel)>[
      ('PENDING', 'Mark picked up'),
      ('PICKUP_ASSIGNED', 'Mark picked up'),
      ('PICKED_UP', 'Mark at workshop'),
      ('PROCESSING', 'Mark ready'),
      ('READY_FOR_DELIVERY', 'Mark out for delivery'),
      ('DELIVERY_ASSIGNED', 'Mark out for delivery'),
      ('OUT_FOR_DELIVERY', 'Mark delivered'),
      ('DELIVERED', null),
      ('CANCELLED', null),
    ];

    for (final (status, expectedLabel) in cases) {
      testWidgets('status $status renders next-step "${expectedLabel ?? 'none'}"', (
        tester,
      ) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-123') {
            return FakeHttpClientAdapter.json(
              testOrderJson(id: 'ord-123', orderNumber: '123', status: status),
            );
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildOrderDetailHarness(
            orderId: 'ord-123',
            auth: auth,
            adapter: adapter,
          ),
        );
        await tester.pumpAndSettle();

        final buttonFinder = find.byKey(
          const ValueKey<String>('order-detail-next-step-button'),
        );
        if (expectedLabel == null) {
          expect(buttonFinder, findsNothing);
        } else {
          expect(buttonFinder, findsOneWidget);
          expect(
            find.descendant(
              of: buttonFinder,
              matching: find.text(expectedLabel),
            ),
            findsOneWidget,
          );
        }
      });
    }
  });

  group('OrderDetailScreen actions, cards, and error states', () {
    testWidgets(
      'Mark picked up and Mark delivered open full-screen Pickup and Delivery flows with no mutation on open',
      (tester) async {
        var currentStatus = 'PENDING';
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-123' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-123',
                orderNumber: '123',
                status: currentStatus,
              ),
            );
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildOrderDetailHarness(
            orderId: 'ord-123',
            auth: auth,
            adapter: adapter,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Coming in the next update'), findsNothing);
        expect(find.text(en.pickupPhotosTitle), findsOneWidget);
        expect(adapter.requests.where((r) => r.method != 'GET'), isEmpty);

        await tester.tap(find.byType(CloseButton));
        await tester.pumpAndSettle();

        // Also verify OUT_FOR_DELIVERY ("Mark delivered") opens Delivery flow with no POST on open.
        currentStatus = 'OUT_FOR_DELIVERY';
        await tester.pumpWidget(
          _buildOrderDetailHarness(
            orderId: 'ord-999',
            auth: auth,
            adapter: FakeHttpClientAdapter((options) {
              if (options.uri.path == '/v1/admin/orders/ord-999' &&
                  options.method == 'GET') {
                return FakeHttpClientAdapter.json(
                  testOrderJson(
                    id: 'ord-999',
                    orderNumber: '999',
                    status: 'OUT_FOR_DELIVERY',
                  ),
                );
              }
              throw StateError(
                'Unexpected request ${options.method} ${options.uri.path}',
              );
            }),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Coming in the next update'), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('delivery-code-input')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'simple step asks "Mark order 123 out for delivery?", shows progress, posts ChangeStatusDto, and refreshes',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        var currentStatus = 'READY_FOR_DELIVERY';
        final postGate = Completer<void>();
        Map<String, Object?>? postedBody;

        final adapter = FakeHttpClientAdapter((options) async {
          if (options.uri.path == '/v1/admin/orders/ord-123' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-123',
                orderNumber: '123',
                status: currentStatus,
              ),
            );
          }
          if (options.uri.path == '/v1/admin/orders/ord-123/status' &&
              options.method == 'POST') {
            postedBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            await postGate.future;
            currentStatus = 'OUT_FOR_DELIVERY';
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-123',
                orderNumber: '123',
                status: currentStatus,
              ),
            );
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildOrderDetailHarness(
            orderId: 'ord-123',
            auth: auth,
            adapter: adapter,
          ),
        );
        await tester.pumpAndSettle();

        final nextStepButton = find.byKey(
          const ValueKey<String>('order-detail-next-step-button'),
        );
        expect(
          find.descendant(
            of: nextStepButton,
            matching: find.text('Mark out for delivery'),
          ),
          findsOneWidget,
        );

        await tester.tap(nextStepButton);
        await tester.pumpAndSettle();

        expect(
          find.text('Mark order 123 out for delivery?'),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('order-next-step-confirm')),
        );
        // Let the request reach the fake adapter (it reads the body asynchronously).
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 10));

        // While POST is in flight, button disables and displays progress spinner.
        final buttonWidget = tester.widget<FilledButton>(nextStepButton);
        expect(buttonWidget.onPressed, isNull);
        expect(
          find.descendant(
            of: nextStepButton,
            matching: find.byType(CircularProgressIndicator),
          ),
          findsOneWidget,
        );
        expect(postedBody, isNotNull);
        expect(postedBody!['status'], 'OUT_FOR_DELIVERY');

        postGate.complete();
        await tester.pumpAndSettle();

        // Refreshed order is now OUT_FOR_DELIVERY -> button becomes "Mark delivered".
        expect(
          find.descendant(
            of: nextStepButton,
            matching: find.text('Mark delivered'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '409 status conflict surfaces the API error message cleanly',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-123' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-123',
                orderNumber: '123',
                status: 'PICKED_UP',
              ),
            );
          }
          if (options.uri.path == '/v1/admin/orders/ord-123/status' &&
              options.method == 'POST') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'statusCode': 409,
              'code': 'INVALID_STATUS_TRANSITION',
              'message':
                  'Price approval is still pending from the customer.',
            }, statusCode: 409);
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildOrderDetailHarness(
            orderId: 'ord-123',
            auth: auth,
            adapter: adapter,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Mark order 123 at workshop?'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('order-next-step-confirm')),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Price approval is still pending from the customer.'),
          findsWidgets,
        );
      },
    );

    testWidgets(
      'Call and Directions launch exact tel: and Google Maps URIs (lat/lng and text fallback)',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);
        final launchedUris = <Uri>[];

        var useCoordinates = true;
        final adapter = FakeHttpClientAdapter((options) {
          return FakeHttpClientAdapter.json(
            testOrderJson(
              id: 'ord-maps',
              orderNumber: '501',
              isExpress: true,
              careNote: 'Delicate silk saree, dry clean only',
              carePhotoUrls: const <String>['https://img.irondost.in/care1.webp'],
              intake: const <String, Object?>{
                'count': 4,
                'note': '1 blouse has loose button',
                'photoUrls': <String>['https://img.irondost.in/intake1.webp'],
                'recordedAt': '2026-12-09T04:00:00.000Z',
                'recordedBy': <String, Object?>{
                  'id': 'admin-1',
                  'name': 'Asha Rao',
                },
              },
              payments: const <Map<String, Object?>>[
                <String, Object?>{
                  'id': 'pay-1',
                  'provider': 'RAZORPAY',
                  'amountPaise': 15000,
                  'reference': 'pay_ref_1',
                  'capturedAt': '2026-12-09T03:35:00.000Z',
                },
              ],
              paidPaise: 15000,
              amountDuePaise: 0,
              dueState: 'NONE',
              paymentMethod: 'ONLINE',
              paymentStatus: 'PAID',
              pickupAddress: testAddressJson(
                formatted:
                    'Plot 18, Street 4, Madhapur, Hyderabad 500081',
                landmark: 'Opposite Metro Pillar 1720',
                latitude: useCoordinates ? 17.4486 : null,
                longitude: useCoordinates ? 78.3908 : null,
              ),
            ),
          );
        });

        await tester.pumpWidget(
          _buildOrderDetailHarness(
            orderId: 'ord-maps',
            auth: auth,
            adapter: adapter,
            launcher: (uri) async {
              launchedUris.add(uri);
              return true;
            },
          ),
        );
        await tester.pumpAndSettle();

        // Header & AppBar titleSpacing
        final appBar = tester.widget<AppBar>(find.byType(AppBar));
        expect(appBar.titleSpacing, 0);
        expect(find.text('Express'), findsWidgets);
        expect(find.text('Priya Nair'), findsOneWidget);
        expect(find.text('+91 98765 01234'), findsOneWidget);

        // Tap Call -> tel:+919876501234
        final callButton = find.byKey(
          const ValueKey<String>('order-detail-call-button'),
        );
        await tester.ensureVisible(callButton);
        await tester.tap(callButton);
        await tester.pump();

        expect(launchedUris, hasLength(1));
        expect(launchedUris.single.toString(), 'tel:+919876501234');

        // Tap Directions with lat/lng -> coordinates Google Maps URL
        final directionsButton = find.byKey(
          const ValueKey<String>('order-detail-directions-button'),
        );
        await tester.ensureVisible(directionsButton);
        await tester.tap(directionsButton);
        await tester.pump();

        expect(launchedUris, hasLength(2));
        expect(
          launchedUris.last.toString(),
          'https://www.google.com/maps/search/?api=1&query=17.4486,78.3908',
        );

        // Scroll through all remaining cards to confirm read parity and zero Partners card.
        expect(
          find.text('Landmark: Opposite Metro Pillar 1720'),
          findsOneWidget,
        );
        expect(find.textContaining('Partners'), findsNothing);

        await tester.scrollUntilVisible(
          find.text(en.orderCareNoteSection),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.text('Delicate silk saree, dry clean only'),
          findsOneWidget,
        );

        await tester.scrollUntilVisible(
          find.text(en.orderIntakeSection),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('1 blouse has loose button'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text(en.orderDeliveryCodeSection),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('4821'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text(en.orderTimelineSection),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Order placed'), findsOneWidget);

        // Now test Directions without lat/lng -> formatted address Google Maps URL
        launchedUris.clear();
        useCoordinates = false;
        // Fresh ProviderScope so the new order id and overrides apply.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          _buildOrderDetailHarness(
            orderId: 'ord-no-coords',
            auth: auth,
            adapter: adapter,
            launcher: (uri) async {
              launchedUris.add(uri);
              return true;
            },
          ),
        );
        await tester.pumpAndSettle();

        final fallbackDirections = find.byKey(
          const ValueKey<String>('order-detail-directions-button'),
        );
        await tester.ensureVisible(fallbackDirections);
        await tester.pumpAndSettle();
        await tester.tap(fallbackDirections);
        await tester.pump();

        expect(launchedUris, hasLength(1));
        expect(launchedUris.single.host, 'www.google.com');
        expect(launchedUris.single.path, '/maps/search/');
        expect(launchedUris.single.queryParameters['api'], '1');
        expect(
          launchedUris.single.queryParameters['query'],
          'Plot 18, Street 4, Madhapur, Hyderabad 500081',
        );
      },
    );

    testWidgets(
      '404 renders Order not found state, and 500 renders ErrorState with Retry',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final notFoundAdapter = FakeHttpClientAdapter(
          (_) => FakeHttpClientAdapter.json(<String, Object?>{
            'statusCode': 404,
            'code': 'ORDER_NOT_FOUND',
            'message': 'Order not found',
          }, statusCode: 404),
        );

        await tester.pumpWidget(
          _buildOrderDetailHarness(
            orderId: 'missing-id',
            auth: auth,
            adapter: notFoundAdapter,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(en.orderNotFoundTitle), findsOneWidget);
        expect(find.byType(ErrorState), findsNothing);

        // 500 error with Retry recovery
        var fail = true;
        final retryAdapter = FakeHttpClientAdapter((_) {
          if (fail) {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'statusCode': 500,
              'message': 'Internal error',
            }, statusCode: 500);
          }
          return FakeHttpClientAdapter.json(
            testOrderJson(id: 'ord-recover', orderNumber: '707'),
          );
        });

        await tester.pumpWidget(
          _buildOrderDetailHarness(
            orderId: 'ord-recover',
            auth: auth,
            adapter: retryAdapter,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ErrorState), findsOneWidget);
        fail = false;
        await tester.tap(find.text(en.commonRetry));
        await tester.pumpAndSettle();

        expect(find.text('707'), findsWidgets);
      },
    );

    testWidgets(
      'refreshes order live when order.updated arrives for matching orderId',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);
        final realtime = FakeRealtimeSource();

        var currentStatus = 'PICKED_UP';
        final adapter = FakeHttpClientAdapter((_) {
          return FakeHttpClientAdapter.json(
            testOrderJson(
              id: 'ord-live',
              orderNumber: '808',
              status: currentStatus,
            ),
          );
        });

        await tester.pumpWidget(
          _buildOrderDetailHarness(
            orderId: 'ord-live',
            auth: auth,
            adapter: adapter,
            realtime: realtime,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Mark at workshop'), findsOneWidget);

        // Unrelated order event does not refetch ord-live.
        final requestsBefore = adapter.requests.length;
        currentStatus = 'PROCESSING';
        realtime.latestConnection.eventsController.add(
          const OrderUpdatedEvent(
            orderId: 'other-order',
            status: OrderStatus.processing,
          ),
        );
        await tester.pumpAndSettle();
        expect(adapter.requests.length, requestsBefore);

        // Matching order event refetches ord-live and updates next-step button to "Mark ready".
        realtime.latestConnection.eventsController.add(
          const OrderUpdatedEvent(
            orderId: 'ord-live',
            status: OrderStatus.processing,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Mark ready'), findsOneWidget);
      },
    );
  });
}
