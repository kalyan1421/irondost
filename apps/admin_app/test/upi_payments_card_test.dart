import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/design/theme.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/features/order_detail/order_detail_screen.dart';
import 'package:irondost_admin/l10n/l10n.dart';
import 'package:irondost_admin/main.dart';

import 'test_helpers.dart';

Widget _buildOrderDetailHarness({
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

/// Widget tests for UPI to shop confirm/reject on Order Detail's Payments card.
///
/// Uses only pre-G36 imports so it compiles and executes RED on the pre-G36 codebase.
void main() {
  group('OrderDetailScreen UPI_SHOP confirm and reject', () {
    testWidgets(
      'pending UPI_SHOP row shows Confirm and Reject while other payments show no buttons, and Confirm posts and refreshes',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        var upiStatus = 'CREATED';
        var confirmCalls = 0;

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/orders/ord-upi' && options.method == 'GET') {
            final paid = upiStatus == 'CAPTURED' ? 20000 : 5000;
            final due = upiStatus == 'CAPTURED' ? 0 : 15000;
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-upi',
                orderNumber: 'ID00301',
                status: 'DELIVERED',
                totalPaise: 20000,
                paidPaise: paid,
                amountDuePaise: due,
                dueState: due > 0 ? 'DUE_AFTER_DELIVERY' : 'NONE',
                paymentStatus: due > 0 ? 'PARTIALLY_PAID' : 'PAID',
                allowedNextStatuses: const <String>[],
              ),
            );
          }
          if (path == '/v1/admin/orders/ord-upi/payments' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(<Map<String, Object?>>[
              <String, Object?>{
                'id': 'pay-cash-1',
                'provider': 'CASH',
                'status': 'CAPTURED',
                'amountPaise': 5000,
                'reference': null,
                'rejectedReason': null,
                'createdAt': '2026-12-09T04:00:00.000Z',
              },
              <String, Object?>{
                'id': 'pay-rzp-1',
                'provider': 'RAZORPAY',
                'status': 'CAPTURED',
                'amountPaise': 0,
                'razorpayPaymentId': 'pay_online_99',
                'reference': null,
                'rejectedReason': null,
                'createdAt': '2026-12-09T04:05:00.000Z',
              },
              <String, Object?>{
                'id': 'pay-upi-pending',
                'provider': 'UPI_SHOP',
                'status': upiStatus,
                'amountPaise': 15000,
                'reference': 'UTR99887766',
                'rejectedReason': null,
                'createdAt': '2026-12-09T05:00:00.000Z',
              },
            ]);
          }
          if (path == '/v1/admin/payments/pay-upi-pending/confirm-upi' &&
              options.method == 'POST') {
            confirmCalls++;
            upiStatus = 'CAPTURED';
            return FakeHttpClientAdapter.json(<String, Object?>{
              'id': 'pay-upi-pending',
              'provider': 'UPI_SHOP',
              'status': 'CAPTURED',
              'amountPaise': 15000,
              'reference': 'UTR99887766',
              'rejectedReason': null,
              'createdAt': '2026-12-09T05:00:00.000Z',
            });
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildOrderDetailHarness(
            orderId: 'ord-upi',
            auth: auth,
            adapter: adapter,
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Payments'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        // Pending UPI_SHOP shows badge, reference, Confirm, and Reject.
        expect(find.text('Waiting for you to confirm'), findsOneWidget);
        expect(find.textContaining('UTR99887766'), findsOneWidget);
        final confirmBtn = find.byKey(
          const ValueKey<String>('payment-confirm-upi-pay-upi-pending'),
        );
        final rejectBtn = find.byKey(
          const ValueKey<String>('payment-reject-upi-pay-upi-pending'),
        );
        expect(confirmBtn, findsOneWidget);
        expect(rejectBtn, findsOneWidget);

        // Other payments show NO confirm or reject buttons.
        expect(
          find.byKey(const ValueKey<String>('payment-confirm-upi-pay-cash-1')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('payment-reject-upi-pay-cash-1')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('payment-confirm-upi-pay-rzp-1')),
          findsNothing,
        );

        // Tap Confirm UPI -> confirm dialog -> posts and refreshes.
        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('upi-confirm-dialog-submit')),
        );
        await tester.pumpAndSettle();

        expect(confirmCalls, 1);
        expect(find.text('Waiting for you to confirm'), findsNothing);
        expect(
          find.byKey(
            const ValueKey<String>('payment-confirm-upi-pay-upi-pending'),
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Reject UPI requires a reason, posts RejectUpiDto, refreshes, and rejected row shows struck-through amount and reason',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        var upiStatus = 'CREATED';
        String? savedReason;
        Map<String, Object?>? postedRejectBody;

        final adapter = FakeHttpClientAdapter((options) {
          final path = options.uri.path;
          if (path == '/v1/admin/orders/ord-upi-rej' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-upi-rej',
                orderNumber: 'ID00302',
                status: 'DELIVERED',
                totalPaise: 18000,
                paidPaise: 0,
                amountDuePaise: 18000,
                dueState: 'DUE_AFTER_DELIVERY',
                paymentStatus: 'UNPAID',
                allowedNextStatuses: const <String>[],
              ),
            );
          }
          if (path == '/v1/admin/orders/ord-upi-rej/payments' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(<Map<String, Object?>>[
              <String, Object?>{
                'id': 'pay-upi-2',
                'provider': 'UPI_SHOP',
                'status': upiStatus,
                'amountPaise': 18000,
                'reference': 'UTR55443322',
                'rejectedReason': savedReason,
                'createdAt': '2026-12-09T06:00:00.000Z',
              },
            ]);
          }
          if (path == '/v1/admin/payments/pay-upi-2/reject-upi' &&
              options.method == 'POST') {
            postedRejectBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            savedReason = postedRejectBody!['reason'] as String?;
            upiStatus = 'FAILED';
            return FakeHttpClientAdapter.json(<String, Object?>{
              'id': 'pay-upi-2',
              'provider': 'UPI_SHOP',
              'status': 'FAILED',
              'amountPaise': 18000,
              'reference': 'UTR55443322',
              'rejectedReason': savedReason,
              'createdAt': '2026-12-09T06:00:00.000Z',
            });
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildOrderDetailHarness(
            orderId: 'ord-upi-rej',
            auth: auth,
            adapter: adapter,
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Payments'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        final rejectBtn = find.byKey(
          const ValueKey<String>('payment-reject-upi-pay-upi-2'),
        );
        await tester.ensureVisible(rejectBtn);
        await tester.tap(rejectBtn);
        await tester.pumpAndSettle();

        final submitFinder = find.byKey(
          const ValueKey<String>('upi-reject-dialog-submit'),
        );
        final reasonFinder = find.byKey(
          const ValueKey<String>('upi-reject-reason-input'),
        );

        // Blocked when empty or < 3 chars.
        expect(tester.widget<FilledButton>(submitFinder).onPressed, isNull);
        await tester.enterText(reasonFinder, 'no');
        await tester.pump();
        expect(tester.widget<FilledButton>(submitFinder).onPressed, isNull);

        // Valid reason enables submit and sends trimmed reason.
        await tester.enterText(
          reasonFinder,
          '  Nothing arrived in the shop account  ',
        );
        await tester.pump();
        expect(tester.widget<FilledButton>(submitFinder).onPressed, isNotNull);

        await tester.tap(submitFinder);
        await tester.pumpAndSettle();

        expect(postedRejectBody, <String, Object?>{
          'reason': 'Nothing arrived in the shop account',
        });

        // Refreshed row shows Rejected badge, struck-through amount, and reason, with no action buttons.
        expect(find.text('Rejected'), findsOneWidget);
        expect(
          find.text('Rejected: Nothing arrived in the shop account'),
          findsOneWidget,
        );
        final amountText = tester.widget<Text>(
          find.byKey(const ValueKey<String>('payment-amount-pay-upi-2')),
        );
        expect(amountText.style?.decoration, TextDecoration.lineThrough);
        expect(
          find.byKey(const ValueKey<String>('payment-confirm-upi-pay-upi-2')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('payment-reject-upi-pay-upi-2')),
          findsNothing,
        );
      },
    );
  });
}
