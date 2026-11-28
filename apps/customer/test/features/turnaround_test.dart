import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/catalogue/catalogue.dart';
import 'package:irondost_customer/features/catalogue/catalogue_screen.dart';
import 'package:irondost_customer/features/schedule/schedule.dart';
import 'package:irondost_customer/features/schedule/schedule_screen.dart';

import '../helpers.dart';

/// Turnaround per service: ironing 20 h, laundry 48 h, dry cleaning 72 h. A basket's delivery starts after its slowest.
void main() {
  List<CatalogCategoryDto> catalog() => [
        testCategory('ironing', 'Ironing', [testItem('shirt', 'Shirt / T-shirt', 1500)]),
        testCategory('laundry', 'Laundry', [testItem('kg', 'Wash & fold', 9000, categoryId: 'laundry')], sortOrder: 1, turnaroundHours: 48),
        testCategory('dry-clean', 'Dry cleaning', [testItem('suit', 'Suit', 40000, categoryId: 'dry-clean')], sortOrder: 2, turnaroundHours: 72),
      ];
  const mixed = {'basket.v1': '{"lines":{"suit":1,"shirt":3},"promoCode":null}'};

  Future<Schedule> settled(ProviderContainer c, ProviderListenable<AsyncValue<Schedule>> p) async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
      final v = c.read(p);
      if (v.hasValue && (v.requireValue.pickup == null || (v.requireValue.deliverySlots?.hasValue ?? false))) return v.requireValue;
    }
    fail('schedule never settled');
  }

  test('the copy names each service, fastest first', () {
    expect(
      turnaroundNote(catalog()),
      'Ironing takes about 20 hours, laundry 48 hours, dry cleaning 72 hours. '
      'Delivery times start after the slowest service in your basket.',
    );
    expect(turnaroundNote([catalog().first]), 'Everything takes about 20 hours. Delivery times start after that.');
    expect(turnaroundNote(const []), isNull);
    expect(backInLabel(catalog()[1]), 'Back in about 48 h');
  });

  test('booking asks for delivery windows with the basket\'s categories, and the slowest sets the turnaround', () async {
    final fake = FakeScheduleRepository()..categoryHours.addAll({'dry-clean': 72});
    final c = ProviderContainer(overrides: [
      scheduleRepositoryProvider.overrideWithValue(fake),
      ...await basketOverrides(saved: mixed, catalog: catalog()),
    ]);
    addTearDown(c.dispose);
    c.listen(scheduleProvider, (_, _) {});
    final s = await settled(c, scheduleProvider);

    expect(fake.deliveryCategories.last, ['dry-clean', 'ironing']);
    expect(c.read(basketTurnaroundHoursProvider), 72);
    // Picked up Saturday 3 Oct evening (ends 8 PM); 72 hours later is Tuesday 8 PM, so Wednesday morning is the first
    // window (ironing alone would allow Sunday evening).
    expect((s.pickup!.date, s.pickup!.slot), ('2026-10-03', TimeSlot.evening));
    expect((s.delivery!.date, s.delivery!.slot), ('2026-10-07', TimeSlot.morning));
  });

  test('changing an order\'s time uses the order\'s own delivery windows', () async {
    final fake = FakeScheduleRepository()..orderHours = 48;
    final c = ProviderContainer(overrides: [scheduleRepositoryProvider.overrideWithValue(fake), ...await basketOverrides()]);
    addTearDown(c.dispose);
    const start = (orderId: 'o-9', pickup: (date: '2026-10-05', slot: TimeSlot.morning), delivery: (date: '2026-10-07', slot: TimeSlot.noon));
    c.listen(rescheduleScheduleProvider(start), (_, _) {});
    final s = await settled(c, rescheduleScheduleProvider(start));

    expect(fake.orderDeliveryAsked.map((a) => a.$1).toSet(), {'o-9'});
    expect(fake.deliveryCategories, isEmpty);
    expect((s.delivery!.date, s.delivery!.slot), ('2026-10-07', TimeSlot.noon));
  });

  testWidgets('the schedule screen explains turnaround, and the delivery sheet gives the basket\'s', (tester) async {
    tester.view
      ..physicalSize = const Size(390 * 3, 1400 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final fake = FakeScheduleRepository()..categoryHours.addAll({'dry-clean': 72});
    await tester.pumpWidget(themed(const ScheduleScreen(), overrides: [
      scheduleRepositoryProvider.overrideWithValue(fake),
      ...await basketOverrides(saved: mixed, catalog: catalog()),
    ]));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ironing takes about 20 hours, laundry 48 hours, dry cleaning 72 hours.'), findsOneWidget);

    await tester.tap(find.text('Change').last);
    await tester.pumpAndSettle();
    expect(find.text("Your basket takes about 72 hours, so earlier windows aren't available."), findsOneWidget);
  });

  testWidgets('each service in the price list says when it comes back', (tester) async {
    await tester.pumpWidget(themed(const CatalogueScreen(service: 'laundry'), overrides: await basketOverrides(catalog: catalog())));
    await tester.pumpAndSettle();
    expect(find.text('Back in about 48 h'), findsOneWidget);
  });
}
