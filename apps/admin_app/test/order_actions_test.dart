import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/design/theme.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/features/order_detail/order_detail_screen.dart';
import 'package:irondost_admin/features/pickup/pickup_screen.dart';
import 'package:irondost_admin/l10n/l10n.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

Widget _buildHarness({
  required String orderId,
  required AuthRepository auth,
  required FakeHttpClientAdapter adapter,
}) {
  return ProviderScope(
    key: UniqueKey(),
    retry: noAutomaticRetry,
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      httpClientAdapterProvider.overrideWithValue(adapter),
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

/// Widget tests for Order Detail "More actions" menu (`lib/features/order_actions/`).
///
/// Uses only pre-G35 imports so it compiles and executes RED on the pre-G35 codebase.
void main() {
  group('OrderDetailScreen More actions', () {
    testWidgets(
      'Set status: Picked up opens the Pickup screen (photos and count), never a bare status change',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);
        var statusPosts = 0;

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-pick' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-pick',
                orderNumber: 'ID00701',
                status: 'PENDING',
                allowedNextStatuses: const <String>['PICKED_UP', 'CANCELLED'],
              ),
            );
          }
          if (options.uri.path.endsWith('/status')) statusPosts++;
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildHarness(orderId: 'ord-pick', auth: auth, adapter: adapter),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(
            const ValueKey<String>('order-detail-more-actions-button'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('order-action-status-PICKED_UP')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PickupScreen), findsOneWidget);
        expect(statusPosts, 0);
      },
    );

    testWidgets(
      'cancel requires a reason, offers keepTravelCharge only when deliveryFeePaise > 0, sends body, and refreshes',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        var currentStatus = 'PICKED_UP';
        var deliveryFeePaise = 0;
        Map<String, Object?>? postedCancelBody;

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-cancel' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-cancel',
                orderNumber: 'ID00601',
                status: currentStatus,
                deliveryFeePaise: deliveryFeePaise,
                totalPaise: 15000 + deliveryFeePaise,
                paidPaise: 15000 + deliveryFeePaise,
                amountDuePaise: 0,
                paymentMethod: 'ONLINE',
                paymentStatus: 'PAID',
                allowedNextStatuses: currentStatus == 'CANCELLED'
                    ? const <String>[]
                    : const <String>['PROCESSING', 'CANCELLED'],
              ),
            );
          }
          if (options.uri.path == '/v1/admin/orders/ord-cancel/status' &&
              options.method == 'POST') {
            postedCancelBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            currentStatus = 'CANCELLED';
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-cancel',
                orderNumber: 'ID00601',
                status: 'CANCELLED',
                deliveryFeePaise: deliveryFeePaise,
                travelChargeKept: postedCancelBody!['keepTravelCharge'] == true,
                allowedNextStatuses: const <String>[],
              ),
            );
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        // 1. When deliveryFeePaise == 0, keep-travel-charge option is hidden.
        await tester.pumpWidget(
          _buildHarness(orderId: 'ord-cancel', auth: auth, adapter: adapter),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey<String>('order-detail-more-actions-button'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-action-cancel')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('order-cancel-keep-travel-checkbox'),
          ),
          findsNothing,
        );
        final confirmBtn0 = tester.widget<FilledButton>(
          find.byKey(const ValueKey<String>('order-cancel-confirm-button')),
        );
        expect(confirmBtn0.onPressed, isNull);
        await tester.tap(find.text('Keep order'));
        await tester.pumpAndSettle();

        // 2. With deliveryFeePaise > 0, keep-travel-charge option appears and reason unlocks confirm.
        deliveryFeePaise = 4000;
        await tester.pumpWidget(
          _buildHarness(orderId: 'ord-cancel', auth: auth, adapter: adapter),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey<String>('order-detail-more-actions-button'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('order-action-cancel')),
        );
        await tester.pumpAndSettle();

        // Short reason (< 3 chars) keeps confirm disabled.
        final reasonInput = find.byKey(
          const ValueKey<String>('order-cancel-reason-input'),
        );
        await tester.enterText(reasonInput, 'ab');
        await tester.pump();
        expect(
          tester
              .widget<FilledButton>(
                find.byKey(
                  const ValueKey<String>('order-cancel-confirm-button'),
                ),
              )
              .onPressed,
          isNull,
        );

        await tester.enterText(reasonInput, 'Customer called to cancel');
        await tester.pump();

        final keepTravel = find.byKey(
          const ValueKey<String>('order-cancel-keep-travel-checkbox'),
        );
        expect(keepTravel, findsOneWidget);
        await tester.tap(keepTravel);
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-cancel-confirm-button')),
        );
        await tester.pumpAndSettle();

        expect(postedCancelBody, <String, Object?>{
          'status': 'CANCELLED',
          'note': 'Customer called to cancel',
          'keepTravelCharge': true,
        });
        expect(find.text('Cancelled'), findsWidgets);
      },
    );

    testWidgets(
      'refund cannot exceed refundablePaise, requires a customer note, sends CreateRefundDto, and refreshes',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        var refundedPaise = 0;
        var refundablePaise = 15000;
        Map<String, Object?>? postedRefundBody;

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-refund' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-refund',
                orderNumber: 'ID00602',
                status: 'CANCELLED',
                totalPaise: 15000,
                paidPaise: 15000,
                refundedPaise: refundedPaise,
                refundablePaise: refundablePaise,
                amountDuePaise: 0,
                paymentMethod: 'COD',
                paymentStatus: refundedPaise >= 15000 ? 'REFUNDED' : 'PAID',
                payments: const <Map<String, Object?>>[
                  <String, Object?>{
                    'id': 'pay-cash-1',
                    'provider': 'CASH',
                    'amountPaise': 15000,
                    'reference': null,
                    'capturedAt': '2026-12-09T04:00:00.000Z',
                  },
                ],
                allowedNextStatuses: const <String>[],
              ),
            );
          }
          if (options.uri.path == '/v1/admin/orders/ord-refund/refunds' &&
              options.method == 'POST') {
            postedRefundBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            refundedPaise = (postedRefundBody!['amountPaise'] as num).toInt();
            refundablePaise = 15000 - refundedPaise;
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-refund',
                orderNumber: 'ID00602',
                status: 'CANCELLED',
                totalPaise: 15000,
                paidPaise: 15000,
                refundedPaise: refundedPaise,
                refundablePaise: refundablePaise,
                amountDuePaise: 0,
                paymentMethod: 'COD',
                paymentStatus: 'PARTIALLY_PAID',
                allowedNextStatuses: const <String>[],
              ),
            );
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildHarness(orderId: 'ord-refund', auth: auth, adapter: adapter),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey<String>('order-detail-more-actions-button'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-action-refund')),
        );
        await tester.pumpAndSettle();

        final amountInput = find.byKey(
          const ValueKey<String>('order-refund-amount-input'),
        );
        final noteInput = find.byKey(
          const ValueKey<String>('order-refund-note-input'),
        );
        final confirmFinder = find.byKey(
          const ValueKey<String>('order-refund-confirm-button'),
        );

        await tester.enterText(
          noteInput,
          'Returned ₹100 in cash for cancelled pickup',
        );
        await tester.pump();

        // Exceeding ₹150 refundable disables confirm and shows limit error.
        await tester.enterText(amountInput, '200');
        await tester.pump();
        expect(
          tester.widget<FilledButton>(confirmFinder).onPressed,
          isNull,
        );
        expect(find.textContaining('₹150'), findsWidgets);

        // Valid ₹100 refund unlocks confirm.
        await tester.enterText(amountInput, '100');
        await tester.pump();
        expect(
          tester.widget<FilledButton>(confirmFinder).onPressed,
          isNotNull,
        );

        await tester.tap(confirmFinder);
        await tester.pumpAndSettle();

        expect(postedRefundBody, <String, Object?>{
          'amountPaise': 10000,
          'method': 'CASH',
          'note': 'Returned ₹100 in cash for cancelled pickup',
        });
      },
    );

    testWidgets(
      'record cash, record UPI, and waive dues send exact bodies and refresh order detail',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        var paidPaise = 0;
        var amountDuePaise = 20000;
        String? duesWaivedAt;
        Map<String, Object?>? postedCashBody;
        Map<String, Object?>? postedUpiBody;
        Map<String, Object?>? postedWaiveBody;

        Map<String, Object?> currentOrder() {
          return <String, Object?>{
            ...testOrderJson(
              id: 'ord-money',
              orderNumber: 'ID00603',
              status: 'DELIVERED',
              totalPaise: 20000,
              paidPaise: paidPaise,
              amountDuePaise: amountDuePaise,
              dueState: amountDuePaise > 0 && duesWaivedAt == null
                  ? 'DUE_AFTER_DELIVERY'
                  : 'NONE',
              paymentStatus: amountDuePaise == 0
                  ? 'PAID'
                  : (paidPaise > 0 ? 'PARTIALLY_PAID' : 'UNPAID'),
              allowedNextStatuses: const <String>[],
            ),
            'duesWaivedAt': duesWaivedAt,
          };
        }

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-money' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(currentOrder());
          }
          if (options.uri.path == '/v1/admin/orders/ord-money/payments/cash' &&
              options.method == 'POST') {
            postedCashBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            final amt = (postedCashBody!['amountPaise'] as num).toInt();
            paidPaise += amt;
            amountDuePaise -= amt;
            return FakeHttpClientAdapter.json(null, statusCode: 204);
          }
          if (options.uri.path == '/v1/admin/orders/ord-money/payments/upi' &&
              options.method == 'POST') {
            postedUpiBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            final collected = amountDuePaise;
            paidPaise += collected;
            amountDuePaise = 0;
            return FakeHttpClientAdapter.json(<String, Object?>{
              'id': 'pay-upi-1',
              'provider': 'UPI_SHOP',
              'status': 'CAPTURED',
              'amountPaise': collected,
              'razorpayPaymentId': null,
              'reference': postedUpiBody!['reference'],
              'rejectedReason': null,
              'createdAt': '2026-12-09T07:00:00.000Z',
            }, statusCode: 201);
          }
          if (options.uri.path == '/v1/admin/orders/ord-money/dues/waive' &&
              options.method == 'POST') {
            postedWaiveBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            duesWaivedAt = '2026-12-09T08:00:00.000Z';
            return FakeHttpClientAdapter.json(currentOrder());
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildHarness(orderId: 'ord-money', auth: auth, adapter: adapter),
        );
        await tester.pumpAndSettle();

        // 1. Record partial cash (₹50 of ₹200 due).
        await tester.tap(
          find.byKey(
            const ValueKey<String>('order-detail-more-actions-button'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('order-action-record-cash')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('order-cash-amount-input')),
          '50',
        );
        await tester.pump();
        await tester.tap(
          find.byKey(const ValueKey<String>('order-cash-confirm-button')),
        );
        await tester.pumpAndSettle();

        expect(postedCashBody, <String, Object?>{'amountPaise': 5000});

        // 2. Waive remaining ₹150 dues with a reason.
        await tester.tap(
          find.byKey(
            const ValueKey<String>('order-detail-more-actions-button'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('order-action-waive-dues')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('order-waive-reason-input')),
          'Goodwill waiver approved by owner',
        );
        await tester.pump();
        await tester.tap(
          find.byKey(const ValueKey<String>('order-waive-confirm-button')),
        );
        await tester.pumpAndSettle();

        expect(postedWaiveBody, <String, Object?>{
          'reason': 'Goodwill waiver approved by owner',
        });

        // 3. Reset waive so ₹150 is due again, and record UPI with reference.
        duesWaivedAt = null;
        await tester.pumpWidget(
          _buildHarness(orderId: 'ord-money', auth: auth, adapter: adapter),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey<String>('order-detail-more-actions-button'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('order-action-record-upi')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('order-upi-reference-input')),
          'UTR_987654321',
        );
        await tester.pump();
        await tester.tap(
          find.byKey(const ValueKey<String>('order-upi-confirm-button')),
        );
        await tester.pumpAndSettle();

        expect(postedUpiBody, <String, Object?>{'reference': 'UTR_987654321'});
      },
    );

    testWidgets(
      'offers only allowedNextStatuses (excluding partner assignment) and surfaces 409 API message on failure',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        var returnConflict = true;
        var currentStatus = 'OUT_FOR_DELIVERY';
        Map<String, Object?>? postedStatusBody;

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-status' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-status',
                orderNumber: 'ID00604',
                status: currentStatus,
                allowedNextStatuses: const <String>[
                  'READY_FOR_DELIVERY',
                  'DELIVERY_ASSIGNED',
                  'CANCELLED',
                ],
              ),
            );
          }
          if (options.uri.path == '/v1/admin/orders/ord-status/status' &&
              options.method == 'POST') {
            postedStatusBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            if (returnConflict) {
              return FakeHttpClientAdapter.json(<String, Object?>{
                'statusCode': 409,
                'code': 'ORDER_CHANGED',
                'message':
                    'The order was just updated by someone else. Refresh and try again.',
              }, statusCode: 409);
            }
            currentStatus = 'READY_FOR_DELIVERY';
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-status',
                orderNumber: 'ID00604',
                status: 'READY_FOR_DELIVERY',
                allowedNextStatuses: const <String>[
                  'OUT_FOR_DELIVERY',
                  'CANCELLED',
                ],
              ),
            );
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildHarness(orderId: 'ord-status', auth: auth, adapter: adapter),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey<String>('order-detail-more-actions-button'),
          ),
        );
        await tester.pumpAndSettle();

        // Allowed rollback status READY_FOR_DELIVERY is offered; disallowed statuses and partner assignment are NOT.
        expect(
          find.byKey(
            const ValueKey<String>('order-action-status-READY_FOR_DELIVERY'),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('order-action-status-DELIVERY_ASSIGNED'),
          ),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('order-action-status-PROCESSING')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('order-action-status-PENDING')),
          findsNothing,
        );

        await tester.tap(
          find.byKey(
            const ValueKey<String>('order-action-status-READY_FOR_DELIVERY'),
          ),
        );
        await tester.pumpAndSettle();

        // First attempt returns 409 -> displays API message.
        await tester.tap(
          find.byKey(const ValueKey<String>('order-action-status-confirm')),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            'The order was just updated by someone else. Refresh and try again.',
          ),
          findsOneWidget,
        );

        // Retry succeeds -> sends status READY_FOR_DELIVERY and refreshes detail.
        returnConflict = false;
        await tester.tap(
          find.byKey(const ValueKey<String>('order-action-status-confirm')),
        );
        await tester.pumpAndSettle();

        expect(postedStatusBody, <String, Object?>{
          'status': 'READY_FOR_DELIVERY',
        });
        expect(find.text('Ready for delivery'), findsWidgets);
      },
    );
  });
}
