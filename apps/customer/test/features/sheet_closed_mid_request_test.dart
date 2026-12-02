import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/features/orders/cancel_order.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';

import '../helpers.dart';

/// A sheet the customer closes while its request is still running must not use `ref` after it is gone: Riverpod
/// throws, the order lists never refresh, and the error lands in Crashlytics.
void main() {
  testWidgets('closing the cancel sheet mid-request still refreshes the order, without an error', (tester) async {
    final repo = FakeOrderRepository()..cancelHold = Completer<void>();
    final order = testOrder(id: 'o-1');
    repo.orders['o-1'] = order;
    await tester.pumpWidget(themed(
      Builder(builder: (context) => Scaffold(
        body: TextButton(onPressed: () => showCancelSheet(context, order), child: const Text('open')),
      )),
      overrides: [orderRepositoryProvider.overrideWithValue(repo)],
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Cancel order').hitTestable().last, warnIfMissed: false);
    await tester.pump();
    // The customer swipes the sheet away before the API answers.
    Navigator.of(tester.element(find.text('open'))).pop();
    await tester.pumpAndSettle();

    repo.cancelHold!.complete();
    await tester.pumpAndSettle();

    expect(repo.cancelled.single.$1, 'o-1');
    expect(tester.takeException(), isNull);
  });
}
