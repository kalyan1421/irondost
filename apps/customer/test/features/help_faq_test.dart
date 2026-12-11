import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/account/help_screen.dart';
import 'package:irondost_customer/features/catalogue/catalogue.dart';
import 'package:irondost_customer/features/startup/startup.dart';

import '../helpers.dart';

void main() {
  final never = Completer<Startup>();

  testWidgets('"When will my clothes come back?" names each service\'s time, not one minimum', (tester) async {
    final catalog = [
      testCategory('ironing', 'Ironing', [testItem('shirt', 'Shirt / T-shirt', 1500)], turnaroundHours: 24),
      testCategory('laundry', 'Wash & fold', [testItem('kg', 'Clothes', 9900, categoryId: 'laundry')],
          sortOrder: 1, turnaroundHours: 48),
      testCategory('dry', 'Dry cleaning', [testItem('suit', 'Suit', 25000, categoryId: 'dry')],
          sortOrder: 2, turnaroundHours: 96),
    ];
    await tester.pumpWidget(themed(const HelpScreen(), overrides: [
      startupProvider.overrideWith((ref) => never.future),
      catalogProvider.overrideWith((ref) => Future.value(catalog)),
    ]));
    await tester.pumpAndSettle();

    // The first question starts open.
    expect(
      find.text('It depends on the service. Ironing takes about 24 hours, wash & fold 48 hours, dry cleaning 96 hours. '
          'Delivery times start after the slowest service in your basket. You pick the delivery window at checkout.'),
      findsOneWidget,
    );
    expect(find.textContaining('at least'), findsNothing);
  });

  testWidgets('until the price list loads, the answer gives the shortest time', (tester) async {
    await tester.pumpWidget(themed(const HelpScreen(), overrides: [
      startupProvider.overrideWith((ref) => never.future),
      catalogProvider.overrideWith((ref) => Completer<List<CatalogCategoryDto>>().future),
    ]));
    await tester.pump();

    expect(find.textContaining('Delivery slots allow at least 20 hours after pickup.'), findsOneWidget);
  });
}
