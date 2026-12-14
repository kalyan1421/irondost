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

/// Delivery step widget tests (Part B).
///
/// Written using only pre-G34 imports/symbols so every test in this file compiles and runs
/// directly on the pre-G34 codebase (failing at runtime because "Mark delivered" opened the
/// G33 "Coming in the next update" placeholder sheet instead of the real delivery flow).
Widget _buildDeliveryTestApp({
  required AuthRepository auth,
  required FakeHttpClientAdapter adapter,
  String orderId = 'ord-del-1',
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

void main() {
  group('Part B — Delivery flow rules', () {
    testWidgets('1. delivery code is sent as code on status DELIVERED', (
      tester,
    ) async {
      final auth = FakeAuthRepository.signedIn();
      addTearDown(auth.dispose);

      var status = 'OUT_FOR_DELIVERY';
      Map<String, Object?>? statusBody;

      final adapter = FakeHttpClientAdapter((options) {
        if (options.uri.path == '/v1/admin/orders/ord-del-1' &&
            options.method == 'GET') {
          return FakeHttpClientAdapter.json(
            testOrderJson(
              id: 'ord-del-1',
              orderNumber: 'ID00401',
              status: status,
              totalPaise: 15000,
              paidPaise: 15000,
              amountDuePaise: 0,
              dueState: 'NONE',
              paymentMethod: 'ONLINE',
              paymentStatus: 'PAID',
              deliveryCode: '7392',
            ),
          );
        }
        if (options.uri.path == '/v1/admin/orders/ord-del-1/status' &&
            options.method == 'POST') {
          statusBody =
              jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
          status = 'DELIVERED';
          return FakeHttpClientAdapter.json(
            testOrderJson(
              id: 'ord-del-1',
              orderNumber: 'ID00401',
              status: status,
              totalPaise: 15000,
              paidPaise: 15000,
              amountDuePaise: 0,
              dueState: 'NONE',
              paymentMethod: 'ONLINE',
              paymentStatus: 'PAID',
            ),
          );
        }
        return FakeHttpClientAdapter.json(null, statusCode: 404);
      });

      await tester.pumpWidget(
        _buildDeliveryTestApp(auth: auth, adapter: adapter),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('order-detail-next-step-button')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Coming in the next update'), findsNothing);

      final confirmFinder = find.byKey(
        const ValueKey<String>('delivery-confirm-button'),
      );
      // Blocked before 4 digits are entered.
      expect(tester.widget<FilledButton>(confirmFinder).onPressed, isNull);

      await tester.enterText(
        find.byKey(const ValueKey<String>('delivery-code-input')),
        '7392',
      );
      await tester.pump();

      expect(tester.widget<FilledButton>(confirmFinder).onPressed, isNotNull);
      await tester.tap(confirmFinder);
      await tester.pumpAndSettle();

      expect(statusBody, <String, Object?>{
        'status': 'DELIVERED',
        'code': '7392',
      });
      expect(find.text('Delivered'), findsWidgets);
    });

    testWidgets(
      '2. "Customer has no code" requires a 3-300 char reason and sends reason without code',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        var status = 'OUT_FOR_DELIVERY';
        Map<String, Object?>? statusBody;

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-del-2' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-del-2',
                orderNumber: 'ID00402',
                status: status,
                totalPaise: 15000,
                paidPaise: 15000,
                amountDuePaise: 0,
                dueState: 'NONE',
                paymentMethod: 'ONLINE',
                paymentStatus: 'PAID',
              ),
            );
          }
          if (options.uri.path == '/v1/admin/orders/ord-del-2/status' &&
              options.method == 'POST') {
            statusBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            status = 'DELIVERED';
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-del-2',
                orderNumber: 'ID00402',
                status: status,
                totalPaise: 15000,
                paidPaise: 15000,
                amountDuePaise: 0,
                dueState: 'NONE',
                paymentMethod: 'ONLINE',
                paymentStatus: 'PAID',
                deliveredWithoutCodeReason:
                    'Customer could not find the code; confirmed by phone',
              ),
            );
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildDeliveryTestApp(
            auth: auth,
            adapter: adapter,
            orderId: 'ord-del-2',
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();

        final noCodeToggle = find.byKey(
          const ValueKey<String>('delivery-no-code-toggle'),
        );
        expect(noCodeToggle, findsOneWidget);
        await tester.tap(noCodeToggle);
        await tester.pumpAndSettle();

        // Code box hidden; confirm disabled until reason has >= 3 chars.
        expect(
          find.byKey(const ValueKey<String>('delivery-code-input')),
          findsNothing,
        );
        final confirmFinder = find.byKey(
          const ValueKey<String>('delivery-confirm-button'),
        );
        expect(tester.widget<FilledButton>(confirmFinder).onPressed, isNull);

        final reasonField = find.byKey(
          const ValueKey<String>('delivery-no-code-reason-input'),
        );
        await tester.enterText(reasonField, 'ab');
        await tester.pump();
        expect(tester.widget<FilledButton>(confirmFinder).onPressed, isNull);

        await tester.enterText(
          reasonField,
          '  Customer could not find the code; confirmed by phone  ',
        );
        await tester.pump();
        expect(tester.widget<FilledButton>(confirmFinder).onPressed, isNotNull);

        await tester.tap(confirmFinder);
        await tester.pumpAndSettle();

        expect(statusBody, <String, Object?>{
          'status': 'DELIVERED',
          'reason': 'Customer could not find the code; confirmed by phone',
        });
        expect(statusBody!.containsKey('code'), isFalse);
      },
    );

    testWidgets(
      '3. Locked hides code entry and wrong-code response shows remaining tries before locking',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        // 3a. Order already locked after 5 wrong tries -> hides code entry immediately.
        final lockedAdapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-locked' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-locked',
                orderNumber: 'ID00403',
                status: 'OUT_FOR_DELIVERY',
                deliveryCodeLocked: true,
                totalPaise: 15000,
                paidPaise: 15000,
                amountDuePaise: 0,
                dueState: 'NONE',
                paymentMethod: 'ONLINE',
                paymentStatus: 'PAID',
              ),
            );
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildDeliveryTestApp(
            auth: auth,
            adapter: lockedAdapter,
            orderId: 'ord-locked',
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('delivery-code-locked-banner')),
          findsOneWidget,
        );
        expect(find.text('Locked'), findsWidgets);
        expect(
          find.byKey(const ValueKey<String>('delivery-code-input')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('delivery-no-code-reason-input')),
          findsOneWidget,
        );

        // 3b. Wrong code shows the API message, then 0 tries left switches to Locked and hides code input.
        var attemptsLeft = 2;
        final triesAdapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-tries' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-tries',
                orderNumber: 'ID00404',
                status: 'OUT_FOR_DELIVERY',
                totalPaise: 15000,
                paidPaise: 15000,
                amountDuePaise: 0,
                dueState: 'NONE',
                paymentMethod: 'ONLINE',
                paymentStatus: 'PAID',
              ),
            );
          }
          if (options.uri.path == '/v1/admin/orders/ord-tries/status' &&
              options.method == 'POST') {
            return FakeHttpClientAdapter.json(<String, Object?>{
              'statusCode': 422,
              'code': 'DELIVERY_CODE_WRONG',
              'message':
                  'That code is not right. Check it with the customer, or deliver without it and give a reason.',
              'details': <String, Object?>{'attemptsLeft': attemptsLeft},
            }, statusCode: 422);
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          _buildDeliveryTestApp(
            auth: auth,
            adapter: triesAdapter,
            orderId: 'ord-tries',
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('delivery-code-input')),
          '0000',
        );
        await tester.pump();
        await tester.tap(
          find.byKey(const ValueKey<String>('delivery-confirm-button')),
        );
        await tester.pumpAndSettle();

        // Admin wrong codes are not counted by the API: show its message, not a tries counter.
        expect(
          find.text(
            'That code is not right. Check it with the customer, or deliver without it and give a reason.',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('tries left'), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('delivery-code-input')),
          findsOneWidget,
        );

        // Fifth wrong attempt (attemptsLeft: 0) transitions into Locked and hides code input.
        attemptsLeft = 0;
        await tester.enterText(
          find.byKey(const ValueKey<String>('delivery-code-input')),
          '1111',
        );
        await tester.pump();
        await tester.tap(
          find.byKey(const ValueKey<String>('delivery-confirm-button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('delivery-code-locked-banner')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('delivery-code-input')),
          findsNothing,
        );
      },
    );

    testWidgets(
      '4. cash and UPI bodies are correct and mutually exclusive when money is due',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        final statusBodies = <Map<String, Object?>>[];

        FakeHttpClientAdapter buildDueAdapter(String orderId) {
          var status = 'OUT_FOR_DELIVERY';
          return FakeHttpClientAdapter((options) {
            if (options.uri.path == '/v1/admin/orders/$orderId' &&
                options.method == 'GET') {
              return FakeHttpClientAdapter.json(
                testOrderJson(
                  id: orderId,
                  orderNumber: 'ID00405',
                  status: status,
                  totalPaise: 24000,
                  paidPaise: 0,
                  amountDuePaise: 24000,
                  dueState: 'PAY_AT_DELIVERY',
                  paymentMethod: 'COD',
                  paymentStatus: 'UNPAID',
                ),
              );
            }
            if (options.uri.path == '/v1/admin/orders/$orderId/status' &&
                options.method == 'POST') {
              statusBodies.add(
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>,
              );
              status = 'DELIVERED';
              return FakeHttpClientAdapter.json(
                testOrderJson(
                  id: orderId,
                  orderNumber: 'ID00405',
                  status: status,
                  totalPaise: 24000,
                  paidPaise: 24000,
                  amountDuePaise: 0,
                  dueState: 'NONE',
                  paymentStatus: 'PAID',
                ),
              );
            }
            return FakeHttpClientAdapter.json(null, statusCode: 404);
          });
        }

        // 4a. Select UPI first, then switch to Cash -> only collectedCash: true is sent (never both).
        await tester.pumpWidget(
          _buildDeliveryTestApp(
            auth: auth,
            adapter: buildDueAdapter('ord-cash'),
            orderId: 'ord-cash',
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('delivery-code-input')),
          '4821',
        );
        await tester.pump();

        final upiOption = find.byKey(
          const ValueKey<String>('delivery-pay-upi'),
        );
        await tester.ensureVisible(upiOption);
        await tester.tap(upiOption);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey<String>('delivery-upi-reference-input')),
          'UTR_123456',
        );
        await tester.pump();

        // Switch to Collected in cash -> UPI field hides and body omits collectedUpi.
        final cashOption = find.byKey(
          const ValueKey<String>('delivery-pay-cash'),
        );
        await tester.ensureVisible(cashOption);
        await tester.tap(cashOption);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('delivery-confirm-button')),
        );
        await tester.pumpAndSettle();

        expect(statusBodies.single, <String, Object?>{
          'status': 'DELIVERED',
          'code': '4821',
          'collectedCash': true,
        });
        expect(statusBodies.single.containsKey('collectedUpi'), isFalse);

        // 4b. Select Cash first, then switch to Paid by UPI with reference -> only collectedUpi: {reference} is sent.
        statusBodies.clear();
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          _buildDeliveryTestApp(
            auth: auth,
            adapter: buildDueAdapter('ord-upi'),
            orderId: 'ord-upi',
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('delivery-code-input')),
          '4821',
        );
        await tester.pump();

        final cashOpt2 = find.byKey(
          const ValueKey<String>('delivery-pay-cash'),
        );
        await tester.ensureVisible(cashOpt2);
        await tester.tap(cashOpt2);
        await tester.pumpAndSettle();

        final upiOpt2 = find.byKey(const ValueKey<String>('delivery-pay-upi'));
        await tester.ensureVisible(upiOpt2);
        await tester.tap(upiOpt2);
        await tester.pumpAndSettle();

        final refInput = find.byKey(
          const ValueKey<String>('delivery-upi-reference-input'),
        );
        await tester.ensureVisible(refInput);
        await tester.enterText(refInput, '  UTR-9876_AB  ');
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey<String>('delivery-confirm-button')),
        );
        await tester.pumpAndSettle();

        expect(statusBodies.single, <String, Object?>{
          'status': 'DELIVERED',
          'code': '4821',
          'collectedUpi': <String, Object?>{'reference': 'UTR-9876_AB'},
        });
        expect(statusBodies.single.containsKey('collectedCash'), isFalse);
      },
    );

    testWidgets(
      '5. invalid UPI reference is rejected before sending any API request',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        var postCount = 0;
        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-bad-upi' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-bad-upi',
                orderNumber: 'ID00406',
                status: 'OUT_FOR_DELIVERY',
                totalPaise: 15000,
                paidPaise: 0,
                amountDuePaise: 15000,
              ),
            );
          }
          if (options.method == 'POST') {
            postCount++;
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildDeliveryTestApp(
            auth: auth,
            adapter: adapter,
            orderId: 'ord-bad-upi',
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('delivery-code-input')),
          '4821',
        );
        await tester.pump();

        final upiOption = find.byKey(
          const ValueKey<String>('delivery-pay-upi'),
        );
        await tester.ensureVisible(upiOption);
        await tester.tap(upiOption);
        await tester.pumpAndSettle();

        final refInput = find.byKey(
          const ValueKey<String>('delivery-upi-reference-input'),
        );
        await tester.ensureVisible(refInput);
        // Too short (< 4 chars) and contains invalid space/punctuation.
        await tester.enterText(refInput, 'ab!');
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey<String>('delivery-confirm-button')),
        );
        await tester.pumpAndSettle();

        expect(postCount, 0);
        expect(
          find.text('Use 4 to 40 letters, digits, - or _.'),
          findsWidgets,
        );
      },
    );

    testWidgets(
      '6. due money with nothing collected calls POST /deliver-with-dues with required reason',
      (tester) async {
        final auth = FakeAuthRepository.signedIn();
        addTearDown(auth.dispose);

        var status = 'OUT_FOR_DELIVERY';
        Map<String, Object?>? duesBody;
        var statusEndpointCalled = false;

        final adapter = FakeHttpClientAdapter((options) {
          if (options.uri.path == '/v1/admin/orders/ord-dues' &&
              options.method == 'GET') {
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-dues',
                orderNumber: 'ID00407',
                status: status,
                totalPaise: 32000,
                paidPaise: 0,
                amountDuePaise: 32000,
                dueState: status == 'DELIVERED'
                    ? 'DUE_AFTER_DELIVERY'
                    : 'PAY_AT_DELIVERY',
              ),
            );
          }
          if (options.uri.path == '/v1/admin/orders/ord-dues/status' &&
              options.method == 'POST') {
            statusEndpointCalled = true;
            return FakeHttpClientAdapter.json(null, statusCode: 500);
          }
          if (options.uri.path ==
                  '/v1/admin/orders/ord-dues/deliver-with-dues' &&
              options.method == 'POST') {
            duesBody =
                jsonDecode(jsonEncode(options.data)) as Map<String, Object?>;
            status = 'DELIVERED';
            return FakeHttpClientAdapter.json(
              testOrderJson(
                id: 'ord-dues',
                orderNumber: 'ID00407',
                status: status,
                totalPaise: 32000,
                paidPaise: 0,
                amountDuePaise: 32000,
                dueState: 'DUE_AFTER_DELIVERY',
              ),
            );
          }
          return FakeHttpClientAdapter.json(null, statusCode: 404);
        });

        await tester.pumpWidget(
          _buildDeliveryTestApp(
            auth: auth,
            adapter: adapter,
            orderId: 'ord-dues',
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('delivery-code-input')),
          '4821',
        );
        await tester.pump();

        final unpaidOption = find.byKey(
          const ValueKey<String>('delivery-pay-unpaid'),
        );
        await tester.ensureVisible(unpaidOption);
        await tester.tap(unpaidOption);
        await tester.pumpAndSettle();

        // Shows web admin deliver-with-dues warning and blocks confirm until reason >= 3 chars.
        expect(find.text('Deliver with ₹320 due?'), findsOneWidget);
        expect(find.text('Why is money still due?'), findsOneWidget);

        final confirmFinder = find.byKey(
          const ValueKey<String>('delivery-confirm-button'),
        );
        expect(tester.widget<FilledButton>(confirmFinder).onPressed, isNull);

        final duesReasonInput = find.byKey(
          const ValueKey<String>('delivery-dues-reason-input'),
        );
        await tester.ensureVisible(duesReasonInput);
        await tester.enterText(
          duesReasonInput,
          'Customer will pay at the shop on Friday',
        );
        await tester.pump();

        expect(tester.widget<FilledButton>(confirmFinder).onPressed, isNotNull);
        await tester.tap(confirmFinder);
        await tester.pumpAndSettle();

        expect(statusEndpointCalled, isFalse);
        expect(duesBody, <String, Object?>{
          'reason': 'Customer will pay at the shop on Friday',
          'code': '4821',
        });
        expect(find.text('Delivered'), findsWidgets);
      },
    );

    testWidgets('7. 409 conflict surfaces the API error message cleanly', (
      tester,
    ) async {
      final auth = FakeAuthRepository.signedIn();
      addTearDown(auth.dispose);

      final adapter = FakeHttpClientAdapter((options) {
        if (options.uri.path == '/v1/admin/orders/ord-409' &&
            options.method == 'GET') {
          return FakeHttpClientAdapter.json(
            testOrderJson(
              id: 'ord-409',
              orderNumber: 'ID00408',
              status: 'OUT_FOR_DELIVERY',
              totalPaise: 15000,
              paidPaise: 15000,
              amountDuePaise: 0,
              dueState: 'NONE',
              paymentMethod: 'ONLINE',
              paymentStatus: 'PAID',
            ),
          );
        }
        if (options.uri.path == '/v1/admin/orders/ord-409/status' &&
            options.method == 'POST') {
          return FakeHttpClientAdapter.json(<String, Object?>{
            'statusCode': 409,
            'code': 'APPROVAL_PENDING',
            'message':
                'The customer must decide the proposed total before this step.',
          }, statusCode: 409);
        }
        return FakeHttpClientAdapter.json(null, statusCode: 404);
      });

      await tester.pumpWidget(
        _buildDeliveryTestApp(
          auth: auth,
          adapter: adapter,
          orderId: 'ord-409',
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('order-detail-next-step-button')),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('delivery-code-input')),
        '4821',
      );
      await tester.pump();

      await tester.tap(
        find.byKey(const ValueKey<String>('delivery-confirm-button')),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'The customer must decide the proposed total before this step.',
        ),
        findsOneWidget,
      );
      // Stays on Delivery view so staff can recover.
      expect(
        find.byKey(const ValueKey<String>('delivery-confirm-button')),
        findsOneWidget,
      );
    });
  });
}
