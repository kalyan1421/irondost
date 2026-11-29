import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/orders/care_note_view.dart';
import 'package:irondost_customer/features/orders/intake_receipt.dart';
import 'package:irondost_customer/features/orders/order_detail_screen.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';

import '../helpers.dart';

void main() {
  // 7:42 PM in India on 3 Oct.
  final at = DateTime.utc(2026, 10, 3, 14, 12);
  OrderIntakeDto intake({int count = 14, String? note, List<String> photos = const []}) =>
      OrderIntakeDto(count: count, note: note, photoUrls: photos, recordedAt: at);

  test('the headline gives the count and the time, with the day when it was not today', () {
    expect(intakeHeadline(intake(), now: DateTime.utc(2026, 10, 3, 15)), 'Counted at pickup · 14 pieces · 7:42 PM');
    expect(intakeHeadline(intake(count: 1), now: DateTime.utc(2026, 10, 5, 6)), 'Counted at pickup · 1 piece · Sat 3 Oct, 7:42 PM');
  });

  Future<void> pump(WidgetTester tester, OrderDto order) async {
    tester.view
      ..physicalSize = const Size(390 * 3, 1400 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final repo = FakeOrderRepository()..orders[order.id] = order;
    final router = testRouter({Routes.orderDetail: () => const _Detail()}, initial: Routes.order(order.id));
    await tester.pumpWidget(themedRouter(router, overrides: [orderRepositoryProvider.overrideWithValue(repo), ...await basketOverrides()]));
    await tester.pumpAndSettle();
  }

  testWidgets('a picked-up order shows the count, the note and a strip of photos that open full screen', (tester) async {
    await pump(
      tester,
      testOrder(
        status: OrderStatus.processing,
        pickedUpAt: at,
        intake: intake(note: '2 shirts have stains', photos: ['https://cdn.test/a.jpg', 'https://cdn.test/b.jpg']),
      ),
    );
    expect(find.byType(IntakeReceipt), findsOneWidget);
    expect(find.textContaining('Counted at pickup · 14 pieces'), findsOneWidget);
    expect(find.text('2 shirts have stains'), findsOneWidget);
    expect(find.byType(PhotoThumbnail), findsNWidgets(2));

    await tester.tap(find.byType(PhotoThumbnail).first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Close photo'), findsOneWidget);
  });

  testWidgets('a delivered order keeps the receipt', (tester) async {
    await pump(tester, testOrder(status: OrderStatus.delivered, pickedUpAt: at, deliveredAt: at.add(const Duration(days: 1)), intake: intake()));
    expect(find.byType(IntakeReceipt), findsOneWidget);
  });

  testWidgets('nothing before the count is recorded', (tester) async {
    await pump(tester, testOrder(status: OrderStatus.pickedUp, pickedUpAt: at));
    expect(find.byType(IntakeReceipt), findsNothing);
  });
}

class _Detail extends StatelessWidget {
  const _Detail();

  @override
  Widget build(BuildContext context) => OrderDetailScreen(orderId: GoRouterState.of(context).pathParameters['id']!);
}
