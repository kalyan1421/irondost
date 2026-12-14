// Full-flow on-device integration test for IronDost Admin against a local API
// running with `AUTH_DEV_BYPASS=true`.
//
// Run via:
//   apps/admin_app/tool/device_tests.sh <device-id>
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/order_detail/order_detail_cards.dart';

import 'helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late LocalAdminFixture fixture;
  String? bookedOrderId;
  String? bookedOrderNumber;

  setUpAll(() async {
    fixture = await prepareLocalFixture();
  });

  /// Taps the first enabled slot option button whose `ValueKey<String>` starts
  /// with [keyPrefix] (for example `'new-order-pickup-slot-'`).
  Future<void> selectFirstAvailableSlot(
    WidgetTester tester,
    String keyPrefix,
  ) async {
    Finder enabledSlots() => find.byWidgetPredicate((widget) {
      final key = widget.key;
      if (key is! ValueKey<String> || !key.value.startsWith(keyPrefix)) {
        return false;
      }
      return widget is InkWell && widget.onTap != null;
    });

    await pumpUntilCondition(tester, () {
      if (enabledSlots().evaluate().isNotEmpty) return true;
      // If every pickup window is full, turn on the capacity override toggle.
      return keyPrefix == 'new-order-pickup-slot-' &&
          find
              .byKey(
                const ValueKey<String>('new-order-capacity-override-switch'),
              )
              .evaluate()
              .isNotEmpty;
    }, reason: 'slot options for $keyPrefix');

    if (enabledSlots().evaluate().isEmpty &&
        keyPrefix == 'new-order-pickup-slot-') {
      await tapByKey(tester, 'new-order-capacity-override-switch');
      await pumpUntil(tester, enabledSlots(), reason: 'overridable full slot');
    }

    final firstKey =
        (enabledSlots().evaluate().first.widget.key! as ValueKey<String>).value;
    await tapByKey(tester, firstKey, reason: 'slot $firstKey');

    final capacityReasonField = find.byKey(
      const ValueKey<String>('new-order-capacity-reason-input'),
    );
    if (capacityReasonField.evaluate().isNotEmpty) {
      await enterTextByKey(
        tester,
        'new-order-capacity-reason-input',
        'Phone booking approved for evening run',
      );
    }
  }

  testWidgets('1. dev sign-in -> Today tab shows', (tester) async {
    await resetAdminAppData();
    await bootAdminApp(tester);

    // A dev build with DEV_ADMIN_PHONE signs in by itself; otherwise use the dev sign-in form.
    final devSubmit = find.byKey(const ValueKey<String>('sign-in-dev-submit'));
    await pumpUntilCondition(
      tester,
      () =>
          devSubmit.evaluate().isNotEmpty ||
          find.byType(TodayScreen).evaluate().isNotEmpty,
      reason: 'Dev sign-in button or Today',
    );
    if (devSubmit.evaluate().isNotEmpty) {
      await enterTextByKey(tester, 'sign-in-dev-phone', fixture.adminPhone);
      // The automatic dev sign-in may finish while the phone is typed in.
      if (devSubmit.evaluate().isNotEmpty) {
        await tapByKey(tester, 'sign-in-dev-submit');
      }
    }

    await waitForTodayReady(tester);
    expect(find.byType(TodayScreen), findsOneWidget);
  });

  testWidgets(
    '2. new order tab -> pick existing customer by phone search -> add 2 items '
    '-> book -> order detail shows it',
    (tester) async {
      await bootAdminApp(tester);
      await waitForTodayReady(tester);

      await tapByKey(tester, 'admin-tab-newOrder');

      // Step 1: Customer search by phone.
      await enterTextByKey(
        tester,
        'new-order-customer-search',
        fixture.customerPhone,
      );
      await pumpFor(tester);
      await tapByKey(
        tester,
        'new-order-customer-${fixture.customerId}',
        reason: 'existing customer result tile',
      );
      await tapEnabledFilledButtonByKey(tester, 'new-order-next-button');

      // Step 2: Address (primary serviceable address auto-selected).
      final outsideField = find.byKey(
        const ValueKey<String>('new-order-outside-reason-input'),
      );
      await pumpUntilCondition(tester, () {
        final nextFinder = find.byKey(
          const ValueKey<String>('new-order-next-button'),
        );
        if (nextFinder.evaluate().isEmpty) return false;
        final enabled =
            tester.widget<FilledButton>(nextFinder).onPressed != null;
        return enabled || outsideField.evaluate().isNotEmpty;
      }, reason: 'address service-area check');
      if (outsideField.evaluate().isNotEmpty) {
        await enterTextByKey(
          tester,
          'new-order-outside-reason-input',
          'Regular Banjara Hills customer',
        );
      }
      await tapEnabledFilledButtonByKey(tester, 'new-order-next-button');

      // Step 3: Add 2 catalogue items (meeting minOrderPaise) and wait for
      // quote.
      for (var i = 0; i < fixture.item1Quantity; i++) {
        await tapByKey(tester, 'new-order-item-inc-${fixture.item1Id}');
      }
      await tapByKey(tester, 'new-order-item-inc-${fixture.item2Id}');
      await pumpUntil(
        tester,
        find.byKey(const ValueKey<String>('new-order-quote-card')),
        reason: 'live quote breakdown card',
      );
      await tapEnabledFilledButtonByKey(tester, 'new-order-next-button');

      // Step 4: Pickup and delivery windows.
      await selectFirstAvailableSlot(tester, 'new-order-pickup-slot-');
      await selectFirstAvailableSlot(tester, 'new-order-delivery-slot-');
      await tapEnabledFilledButtonByKey(tester, 'new-order-next-button');

      // Step 5: Review & place order (COD default).
      await tapByKey(tester, 'new-order-payment-COD');
      await tapEnabledFilledButtonByKey(tester, 'new-order-place-button');

      // Verify Order Detail opens and displays the booked order.
      await pumpUntil(
        tester,
        find.byType(OrderHeaderCard),
        timeout: const Duration(seconds: 30),
        reason: 'Order detail header card',
      );
      final order = tester
          .widget<OrderHeaderCard>(find.byType(OrderHeaderCard))
          .order;
      bookedOrderId = order.id;
      bookedOrderNumber = order.orderNumber;

      expect(bookedOrderNumber, isNotEmpty);
      expect(find.text(bookedOrderNumber!), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    '3. on that order: mark picked up -> at workshop -> out for delivery -> '
    'delivered with cash',
    (tester) async {
      final orderId = bookedOrderId;
      final orderNumber = bookedOrderNumber;
      expect(orderId, isNotNull, reason: 'Flow 2 must book the order first.');
      expect(orderNumber, isNotNull);

      await bootAdminApp(tester);
      await waitForTodayReady(tester);

      // Open the booked order from the Orders tab via ValueKey finders.
      await tapByKey(tester, 'admin-tab-orders');
      await enterTextByKey(tester, 'orders-search-input', orderNumber!);
      await pumpFor(tester);
      await tapByKey(tester, 'orders-row-$orderId');

      OrderStatus currentDetailStatus() => tester
          .widget<OrderHeaderCard>(find.byType(OrderHeaderCard))
          .order
          .status;

      await pumpUntil(
        tester,
        find.byType(OrderHeaderCard),
        reason: 'Order detail loaded',
      );

      // Step A: Mark picked up (upload 1 intake photo -> confirm).
      await tapByKey(tester, 'order-detail-next-step-button');
      await tapByKey(
        tester,
        'photo-add-camera',
        reason: 'Pickup camera upload button',
      );
      await tapEnabledFilledButtonByKey(
        tester,
        'pickup-confirm-button',
        timeout: const Duration(seconds: 30),
        reason: 'Pickup confirm button after photo upload',
      );
      await pumpUntilCondition(
        tester,
        () =>
            find.byType(OrderHeaderCard).evaluate().isNotEmpty &&
            currentDetailStatus() == OrderStatus.pickedUp,
        timeout: const Duration(seconds: 30),
        reason: 'Order detail refreshed to Picked up',
      );

      // Step B: Mark at workshop (PICKED_UP -> PROCESSING).
      await tapByKey(tester, 'order-detail-next-step-button');
      await tapByKey(tester, 'order-next-step-confirm');
      await pumpUntilCondition(
        tester,
        () =>
            find.byType(OrderHeaderCard).evaluate().isNotEmpty &&
            currentDetailStatus() == OrderStatus.processing,
        timeout: const Duration(seconds: 25),
        reason: 'Order detail refreshed to At workshop',
      );

      // Step C: Advance from workshop through Ready to Out for delivery.
      await tapByKey(tester, 'order-detail-next-step-button');
      await tapByKey(tester, 'order-next-step-confirm');
      await pumpUntilCondition(
        tester,
        () =>
            find.byType(OrderHeaderCard).evaluate().isNotEmpty &&
            currentDetailStatus() == OrderStatus.readyForDelivery,
        timeout: const Duration(seconds: 25),
        reason: 'Order detail refreshed to Ready for delivery',
      );

      await tapByKey(tester, 'order-detail-next-step-button');
      await tapByKey(tester, 'order-next-step-confirm');
      await pumpUntilCondition(
        tester,
        () =>
            find.byType(OrderHeaderCard).evaluate().isNotEmpty &&
            currentDetailStatus() == OrderStatus.outForDelivery,
        timeout: const Duration(seconds: 25),
        reason: 'Order detail refreshed to Out for delivery',
      );

      // Step D: Mark delivered with cash.
      final deliveryCode = await fetchCustomerDeliveryCode(
        orderId: orderId!,
        customerPhone: fixture.customerPhone,
      );
      await tapByKey(tester, 'order-detail-next-step-button');
      if (deliveryCode != null) {
        await enterTextByKey(tester, 'delivery-code-input', deliveryCode);
      } else {
        await tapByKey(tester, 'delivery-no-code-toggle');
        await enterTextByKey(
          tester,
          'delivery-no-code-reason-input',
          'Verified customer identity at doorstep',
        );
      }
      await tapByKey(tester, 'delivery-pay-cash');
      await tapEnabledFilledButtonByKey(
        tester,
        'delivery-confirm-button',
        timeout: const Duration(seconds: 30),
        reason: 'Delivery confirm button',
      );

      await pumpUntilCondition(
        tester,
        () =>
            find.byType(OrderHeaderCard).evaluate().isNotEmpty &&
            currentDetailStatus() == OrderStatus.delivered,
        timeout: const Duration(seconds: 30),
        reason: 'Order detail refreshed to Delivered',
      );
      expect(find.text(en.statusDelivered), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('order-detail-next-step-button')),
        findsNothing,
      );
    },
  );

  testWidgets(
    '4. orders tab -> search the order number -> status shows Delivered',
    (tester) async {
      final orderId = bookedOrderId;
      final orderNumber = bookedOrderNumber;
      expect(orderId, isNotNull);
      expect(orderNumber, isNotNull);

      await bootAdminApp(tester);
      await waitForTodayReady(tester);

      await tapByKey(tester, 'admin-tab-orders');
      await tapByKey(tester, 'orders-tab-done');
      await enterTextByKey(tester, 'orders-search-input', orderNumber!);
      await pumpFor(tester);

      final rowFinder = find.byKey(ValueKey<String>('orders-row-$orderId'));
      await pumpUntil(
        tester,
        rowFinder,
        reason: 'Delivered order row in search results',
      );
      expect(
        find.descendant(of: rowFinder, matching: find.text(en.statusDelivered)),
        findsOneWidget,
      );
    },
  );

  testWidgets('5. me tab -> sign out -> sign-in screen shows', (tester) async {
    await bootAdminApp(tester);
    await waitForTodayReady(tester);

    await tapByKey(tester, 'admin-tab-me');
    await tapByKey(tester, 'me-sign-out');
    await tapByKey(tester, 'me-sign-out-confirm');

    await pumpUntil(
      tester,
      find.byKey(const ValueKey<String>('sign-in-email')),
      reason: 'Sign-in screen after sign out',
    );
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('sign-in-dev-submit')),
      findsOneWidget,
    );
  });
}
