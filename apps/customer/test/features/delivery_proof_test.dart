import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/orders/care_note_view.dart';
import 'package:irondost_customer/features/orders/delivery_proof.dart';
import 'package:irondost_customer/features/orders/order_detail_screen.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';

import '../helpers.dart';

void main() {
  // 7:42 PM in India on 3 Oct.
  final at = DateTime.utc(2026, 10, 3, 14, 12);
  OrderDeliveryDto delivery([int count = 1]) => OrderDeliveryDto(
        photos: [for (var i = 0; i < count; i++) DeliveryPhotoDto(url: 'https://cdn.test/delivery/$i.webp', takenAt: at)],
      );

  test('the headline says when the photo was taken, with the day when it was not today', () {
    expect(deliveryPhotoHeadline(delivery(), now: DateTime.utc(2026, 10, 3, 15)), 'Delivery photo · 7:42 PM');
    expect(deliveryPhotoHeadline(delivery(2), now: DateTime.utc(2026, 10, 5, 6)), 'Delivery photos · Sat 3 Oct, 7:42 PM');
  });

  Future<void> pump(WidgetTester tester, OrderDto order) async {
    tester.view
      ..physicalSize = const Size(390 * 3, 1600 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final repo = FakeOrderRepository()..orders[order.id] = order;
    final router = testRouter({Routes.orderDetail: () => const _Detail()}, initial: Routes.order(order.id));
    await tester.pumpWidget(themedRouter(router, overrides: [orderRepositoryProvider.overrideWithValue(repo), ...await basketOverrides()]));
    await tester.pumpAndSettle();
  }

  testWidgets('a delivered order shows the delivery photo, which opens full size', (tester) async {
    await pump(tester, testOrder(status: OrderStatus.delivered, pickedUpAt: at, deliveredAt: at, delivery: delivery()));
    expect(find.byType(DeliveryProof), findsOneWidget);
    expect(find.textContaining('Delivery photo ·'), findsOneWidget);
    expect(find.text('Taken by the partner when they handed over your clothes.'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Delivery photo 1 of 1')), findsOneWidget);

    await tester.tap(find.descendant(of: find.byType(DeliveryProof), matching: find.byType(PhotoThumbnail)));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Close photo'), findsOneWidget);
  });

  testWidgets('nothing without photos (staff deliveries, older orders)', (tester) async {
    await pump(tester, testOrder(status: OrderStatus.delivered, pickedUpAt: at, deliveredAt: at));
    expect(find.byType(DeliveryProof), findsNothing);
    await pump(tester, testOrder(status: OrderStatus.delivered, pickedUpAt: at, deliveredAt: at, delivery: const OrderDeliveryDto(photos: [])));
    expect(find.byType(DeliveryProof), findsNothing);
  });
}

class _Detail extends StatelessWidget {
  const _Detail();

  @override
  Widget build(BuildContext context) => OrderDetailScreen(orderId: GoRouterState.of(context).pathParameters['id']!);
}
