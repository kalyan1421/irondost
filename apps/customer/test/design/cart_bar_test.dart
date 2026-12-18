import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/design/widgets/cart_bar.dart';
import 'package:irondost_customer/features/startup/startup.dart';

import '../helpers.dart';

void main() {
  PublicConfigDto config(num? freeAbove, num fee) => PublicConfigDto(
        appName: 'IronDost',
        supportPhone: null,
        supportEmail: null,
        minOrderPaise: 0,
        deliveryFeePaise: fee,
        freeDeliveryAbovePaise: freeAbove,
        minTurnaroundHours: 20,
        maxAdvanceDays: 30,
        expressEnabled: false,
        expressTurnaroundHours: 24,
        expressSurchargePercent: 50,
        expressMinFeePaise: 3000,
        slots: const [],
      );

  Future<void> pump(WidgetTester tester, {required num total, num? freeAbove, num fee = 4000}) async {
    await tester.pumpWidget(themed(
      Scaffold(bottomNavigationBar: CartBar(count: 2, totalPaise: total, onReview: () {})),
      overrides: [
        startupProvider.overrideWith((ref) async => Startup(config: config(freeAbove, fee), installedVersion: '2.4.3')),
      ],
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('below the free-travel amount it says how much more, with a progress line', (tester) async {
    await pump(tester, total: 16000, freeAbove: 20000);
    expect(find.text('₹40 more for free travel'), findsOneWidget);
    expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, closeTo(0.8, 0.001));
  });

  testWidgets('at the amount it shows the item count', (tester) async {
    await pump(tester, total: 20000, freeAbove: 20000);
    expect(find.text('2 items'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('with no travel charge there is nothing to save, so no hint', (tester) async {
    await pump(tester, total: 5000, freeAbove: 20000, fee: 0);
    expect(find.text('2 items'), findsOneWidget);
  });

  testWidgets('with no free-travel amount set it shows the item count', (tester) async {
    await pump(tester, total: 5000);
    expect(find.text('2 items'), findsOneWidget);
  });
}
