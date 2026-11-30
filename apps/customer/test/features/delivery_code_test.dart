import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/home/home_screen.dart';
import 'package:irondost_customer/features/orders/delivery_code_card.dart';
import 'package:irondost_customer/features/orders/order_detail_screen.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';

import '../helpers.dart';

void main() {
  // Tomorrow in IST, so an order on its way is never "late" whatever time the test runs.
  final tomorrow = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30, days: 1)).toIso8601String().substring(0, 10);

  OrderDto onTheWay({String? code}) =>
      testOrder(status: OrderStatus.outForDelivery, deliveryDate: tomorrow, pickupDate: '2026-10-01', deliveryCode: code);

  group('deliveryCodeOf', () {
    test('is the code when the server sends one, and nothing otherwise', () {
      expect(deliveryCodeOf(onTheWay(code: '4821')), '4821');
      expect(deliveryCodeOf(onTheWay(code: '0042')), '0042');
      expect(deliveryCodeOf(onTheWay()), isNull);
      expect(deliveryCodeOf(onTheWay(code: ' ')), isNull);
    });

    test('is read digit by digit', () {
      expect(spokenDigits('4821'), '4 8 2 1');
    });
  });

  group('order detail', () {
    Future<void> open(WidgetTester tester, OrderDto order) async {
      tester.view
        ..physicalSize = const Size(390 * 3, 1400 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final router = testRouter({Routes.orderDetail: () => const _Detail()}, initial: Routes.order(order.id), initialExtra: order);
      await tester.pumpWidget(
        themedRouter(
          router,
          overrides: [
            orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..orders[order.id] = order),
            ...await basketOverrides(),
          ],
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the delivery code big, with what to do with it', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester, onTheWay(code: '4821'));
      expect(find.byType(DeliveryCodeCard), findsOneWidget);
      expect(find.text('Delivery code'), findsOneWidget);
      expect(find.text('4821'), findsOneWidget);
      expect(find.text('Share it with the partner at the door.'), findsOneWidget);
      final digits = tester.widget<Text>(find.byKey(const ValueKey('delivery-code-digits')));
      expect(digits.style!.fontSize, greaterThanOrEqualTo(28));
      expect(find.bySemanticsLabel('Delivery code 4 8 2 1. Share it with the partner at the door.'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('shows no code card when the server sends no code', (tester) async {
      await open(tester, onTheWay());
      expect(find.byType(DeliveryCodeCard), findsNothing);
      expect(find.text('Delivery code'), findsNothing);
    });
  });

  group('home active order', () {
    Future<void> openHome(WidgetTester tester, OrderDto order) async {
      tester.view
        ..physicalSize = const Size(390 * 2, 844 * 2)
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final router = testRouter({
        Routes.home: () => const HomeScreen(),
        Routes.orderDetail: () => const Text('ORDER PAGE'),
      }, initial: Routes.home);
      await tester.pumpWidget(
        themedRouter(
          router,
          overrides: [
            ...await basketOverrides(),
            addressRepositoryProvider.overrideWithValue(FakeAddressRepository([testAddress()])),
            orderRepositoryProvider.overrideWithValue(FakeOrderRepository()..listed.add(order)),
          ],
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('carries the code in one line while the order is on its way back', (tester) async {
      await openHome(tester, onTheWay(code: '4821'));
      expect(find.byType(DeliveryCodeLine), findsOneWidget);
      expect(find.text('Delivery code 4821 · share it at the door'), findsOneWidget);
      expect(find.text('Track'), findsOneWidget);
    });

    testWidgets('has no code line without a code', (tester) async {
      await openHome(tester, onTheWay());
      expect(find.byType(DeliveryCodeLine), findsNothing);
      expect(find.text('Track'), findsOneWidget);
    });
  });
}

class _Detail extends StatelessWidget {
  const _Detail();

  @override
  Widget build(BuildContext context) {
    final state = GoRouterState.of(context);
    return OrderDetailScreen(orderId: state.pathParameters['id']!, initial: state.extra as OrderDto?);
  }
}
