import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/home/home_screen.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';

import '../helpers.dart';

void main() {
  // The white washing-machine mark in Home's header. Bright white glares on the dark header, so dark mode dims it.
  Future<void> openHome(WidgetTester tester, Brightness brightness) async {
    tester.view
      ..physicalSize = const Size(390 * 2, 844 * 2)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final router = testRouter({Routes.home: () => const HomeScreen()}, initial: Routes.home);
    await tester.pumpWidget(
      themedRouter(
        router,
        brightness: brightness,
        overrides: [
          ...await basketOverrides(),
          addressRepositoryProvider.overrideWithValue(FakeAddressRepository([testAddress()])),
          orderRepositoryProvider.overrideWithValue(FakeOrderRepository()),
        ],
      ),
    );
    await tester.pumpAndSettle();
  }

  final mark = find.byWidgetPredicate(
    (w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == 'assets/brand/irondost-mark.png',
  );

  double markOpacity(WidgetTester tester) {
    final dims = find.ancestor(of: mark, matching: find.byType(Opacity));
    if (dims.evaluate().isEmpty) return 1;
    return tester.widget<Opacity>(dims.first).opacity;
  }

  testWidgets('in dark mode the header mark is dimmed to about 90%', (tester) async {
    await openHome(tester, Brightness.dark);
    expect(mark, findsOneWidget);
    expect(markOpacity(tester), closeTo(0.9, 0.001));
  });

  testWidgets('in light mode the header mark is drawn at full strength', (tester) async {
    await openHome(tester, Brightness.light);
    expect(mark, findsOneWidget);
    expect(markOpacity(tester), 1);
  });
}
