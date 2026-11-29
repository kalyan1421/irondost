import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/core/order_missed.dart';
import 'package:irondost_customer/core/order_timeline.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/design/widgets/order_card.dart';
import 'package:irondost_customer/design/widgets/status_chip.dart';
import 'package:irondost_customer/features/orders/order_bill_screen.dart';
import 'package:irondost_customer/features/orders/order_detail_screen.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/support/support.dart';

import '../helpers.dart';

/// The order clock is pinned to the morning of `testToday` (Sat 3 Oct) by `test/flutter_test_config.dart`, so a pickup
/// booked for Fri 2 Oct, 11 AM – 4 PM, has been missed.
OrderDto missedOrder({bool canReschedule = true, int paidPaise = 13000}) => testOrder(
      pickupDate: '2026-10-02',
      pickupLabel: '11:00–16:00',
      deliveryDate: '2026-10-03',
      method: PaymentMethod.online,
      paymentStatus: paidPaise > 0 ? PaymentStatus.paid : PaymentStatus.unpaid,
      totalPaise: 13000,
      paidPaise: paidPaise,
      dispatchFailedAt: DateTime.utc(2026, 10, 1, 19, 35),
      canReschedule: canReschedule,
    );

void main() {
  late List<Uri> launched;

  Future<GoRouter> pump(WidgetTester tester, OrderDto order, {String? initial, Brightness brightness = Brightness.light}) async {
    tester.view
      ..physicalSize = const Size(390 * 3, 1800 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    launched = [];
    final router = GoRouter(
      initialLocation: initial ?? Routes.order(order.id),
      initialExtra: order,
      routes: [
        GoRoute(path: Routes.orderDetail, builder: (_, s) => OrderDetailScreen(orderId: s.pathParameters['id']!, initial: s.extra as OrderDto?)),
        GoRoute(path: Routes.orderBill, builder: (_, s) => OrderBillScreen(orderId: s.pathParameters['id']!, initial: s.extra as OrderDto?)),
        GoRoute(path: Routes.orderReschedule, builder: (_, _) => const Text('RESCHEDULE PAGE')),
        GoRoute(path: Routes.reportProblem, builder: (_, _) => const Text('REPORT PAGE')),
        GoRoute(path: Routes.orders, builder: (_, _) => const Text('ORDERS PAGE')),
      ],
    );
    await tester.pumpWidget(themedRouter(router, brightness: brightness, overrides: [
      ...await basketOverrides(),
      orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..orders[order.id] = order),
      supportLauncherProvider.overrideWithValue((uri) async {
        launched.add(uri);
        return true;
      }),
    ]));
    await tester.pumpAndSettle();
    return router;
  }

  group('the words', () {
    final now = DateTime.utc(2026, 11, 28);
    final real = testOrder(pickupDate: '2026-11-04', pickupLabel: '11:00–16:00', canReschedule: true);

    test('the Home headline and action name a missed pickup', () {
      expect(activeOrderHeadline(real, now: now), 'Missed pickup · pick a new time');
      expect(activeOrderActionLabel(real, now: now), 'Pick a new time');
      expect(orderStatusLabel(real, now: now), 'Missed pickup');
      expect(activeOrderHeadline(real, now: DateTime.utc(2026, 11, 4, 6)), 'Booked');
      expect(activeOrderActionLabel(real, now: DateTime.utc(2026, 11, 4, 6)), 'Track');
    });

    test('the timeline and the now line say the pickup was missed, and drop stale estimates', () {
      final steps = buildTimeline(real, clock: now);
      expect(steps.first.meta, 'Pickup missed on Wed 4 Nov');
      expect(steps[1].meta, isNull);
      expect(steps.last.meta, isNull);
      expect(nowLine(real, now: now), 'We missed your pickup on Wed 4 Nov');
    });
  });

  group('order detail', () {
    testWidgets('a missed pickup: amber hero with the date, a new time first, cancel with the refund, and support', (tester) async {
      final router = await pump(tester, missedOrder());

      expect(find.textContaining('We missed your'), findsOneWidget);
      expect(find.text('on Fri 2 Oct, 11 AM ⁠–⁠ 4 PM'), findsOneWidget);
      expect(find.text('Pickup running late'), findsNothing);
      expect(find.textContaining('All our partners nearby are busy'), findsNothing, reason: 'no "by 4 PM" once the window has passed');
      expect(find.text('Pickup missed on Fri 2 Oct'), findsOneWidget, reason: 'the timeline');
      expect(find.text("We're still finding a partner for your pickup"), findsNothing, reason: 'the hero already says it');
      expect(find.text('Change pickup time'), findsNothing, reason: 'the hero offers the new time');
      expect(find.text('Cancel and refund ₹130'), findsOneWidget);
      expect(find.text('WhatsApp us'), findsOneWidget);
      expect(find.text('Call us'), findsOneWidget);

      await tester.tap(find.text('WhatsApp us'));
      await tester.pumpAndSettle();
      expect(launched.single.queryParameters['text'], startsWith('Order ID001046'));

      await tester.tap(find.text('Pick a new time'));
      await tester.pumpAndSettle();
      expect(router.state.matchedLocation, Routes.reschedule('o-1'));
    });

    testWidgets('an unpaid missed pickup that cannot be moved: cancel and support only', (tester) async {
      await pump(tester, missedOrder(canReschedule: false, paidPaise: 0));
      expect(find.text('Pick a new time'), findsNothing);
      expect(find.text('Cancel order'), findsOneWidget);
      expect(find.textContaining('Message or call us'), findsOneWidget);
    });

    testWidgets('renders in dark mode without errors', (tester) async {
      await pump(tester, missedOrder(), brightness: Brightness.dark);
      expect(tester.takeException(), isNull);
      expect(find.textContaining('We missed your'), findsOneWidget);
    });

    testWidgets('before pickup only WhatsApp is offered; once picked up, reporting a problem too', (tester) async {
      await pump(tester, testOrder());
      expect(find.text('Chat on WhatsApp'), findsOneWidget);
      expect(find.text('Report a problem'), findsNothing);
      expect(find.text('Reports for this order'), findsNothing);
    });

    testWidgets('once picked up, a problem can be reported', (tester) async {
      final router = await pump(tester, testOrder(status: OrderStatus.processing, pickedUpAt: DateTime.utc(2026, 10, 1, 12)));
      expect(find.text('Report a problem'), findsOneWidget);
      expect(find.text('Reports for this order'), findsOneWidget);
      await tester.tap(find.text('Report a problem'));
      await tester.pumpAndSettle();
      expect(router.state.matchedLocation, Routes.report('o-1'));
    });
  });

  group('items and bill', () {
    testWidgets('a missed pickup heads the bill with the missed day, not the old delivery date; nothing due, no Due row', (tester) async {
      await pump(tester, missedOrder(), initial: Routes.bill('o-1'));
      expect(find.text('Pickup missed on Fri 2 Oct'), findsOneWidget);
      expect(find.textContaining('Delivery'), findsNothing);
      expect(find.text('Due'), findsNothing);
    });

    testWidgets('money still owed shows as Due', (tester) async {
      await pump(tester, testOrder(status: OrderStatus.processing, pickedUpAt: DateTime.utc(2026, 10, 1, 12)), initial: Routes.bill('o-1'));
      expect(find.text('Due'), findsOneWidget);
    });
  });

  group('order card', () {
    Future<void> card(WidgetTester tester, OrderDto order, {VoidCallback? onReschedule, VoidCallback? onOpen}) async {
      await tester.pumpWidget(themed(Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: OrderCard(order: order, onOpen: onOpen ?? () {}, onPay: () {}, onReschedule: onReschedule),
        ),
      )));
      await tester.pumpAndSettle();
    }

    testWidgets('a missed pickup reads "Missed pickup" and offers a new time instead of Track', (tester) async {
      var rescheduled = 0;
      await card(tester, missedOrder(), onReschedule: () => rescheduled++);
      expect(find.text('Missed pickup'), findsOneWidget);
      expect(find.text('Booked'), findsNothing);
      expect(find.text('Track'), findsNothing);
      expect(find.text('Pickup missed'), findsOneWidget);
      expect(find.text('After the new pickup'), findsOneWidget);
      await tester.tap(find.text('Pick a new time'));
      expect(rescheduled, 1);
    });

    testWidgets('an on-time order: status and number on one row, items in brief, hours kept together', (tester) async {
      await card(tester, testOrder());
      expect(find.text('Booked'), findsOneWidget);
      expect(find.text('Track'), findsOneWidget);
      final status = tester.getBottomLeft(find.text('Booked'));
      final number = tester.getBottomLeft(find.text('ID001046'));
      expect((status.dy - number.dy).abs(), lessThan(6), reason: 'the number sits on the status row');
      expect(find.textContaining('17 items · '), findsOneWidget);
      expect(find.textContaining('4 ⁠–⁠ 8 PM'), findsNWidgets(2), reason: 'pickup and delivery');
    });

    testWidgets('the status chip names a missed pickup in the warning tone', (tester) async {
      await tester.pumpWidget(themed(Scaffold(body: StatusChip.order(missedOrder()))));
      expect(find.text('Missed pickup'), findsOneWidget);
    });
  });
}
