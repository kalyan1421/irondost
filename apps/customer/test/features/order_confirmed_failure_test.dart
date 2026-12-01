import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/orders/order_confirmed_screen.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';

import '../helpers.dart';

void main() {
  testWidgets('without the order in hand, a failed fetch offers Try again instead of spinning forever', (tester) async {
    final repo = FakeOrderRepository()..getFailure = const ApiFailure(ApiFailureKind.offline);
    await tester.pumpWidget(themed(
      const OrderConfirmedScreen(orderId: 'o-1'),
      overrides: [orderRepositoryProvider.overrideWithValue(repo)],
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text("Couldn't load this order"), findsOneWidget);

    // Back online: Try again loads it.
    repo
      ..getFailure = null
      ..orders['o-1'] = testOrder(id: 'o-1');
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text("Couldn't load this order"), findsNothing);
  });
}
