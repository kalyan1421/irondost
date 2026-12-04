import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/core/slots.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/schedule/schedule.dart';
import 'package:irondost_customer/features/schedule/schedule_screen.dart';
import 'package:irondost_customer/features/startup/startup.dart';

import '../helpers.dart';

void main() {
  const config = PublicConfigDto(
    appName: 'IronDost',
    supportPhone: '+917993434932',
    supportEmail: null,
    minOrderPaise: 0,
    deliveryFeePaise: 0,
    freeDeliveryAbovePaise: null,
    minTurnaroundHours: 20,
    maxAdvanceDays: 30,
    expressEnabled: false,
    expressTurnaroundHours: 24,
    expressSurchargePercent: 50,
    expressMinFeePaise: 3000,
    slots: [],
  );

  Future<(ProviderContainer, FakeScheduleRepository)> pump(WidgetTester tester, {FakeScheduleRepository? repo}) async {
    final fake = repo ?? FakeScheduleRepository();
    // A phone, so nothing a customer can reach is below the fold.
    tester.view
      ..physicalSize = const Size(390 * 3, 844 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      themed(
        const ScheduleScreen(),
        overrides: [
          scheduleRepositoryProvider.overrideWithValue(fake),
          startupProvider.overrideWith((ref) async => const Startup(config: config, installedVersion: '2.0.0')),
          ...await basketOverrides(),
        ],
      ),
    );
    await tester.pumpAndSettle();
    return (ProviderScope.containerOf(tester.element(find.byType(Scaffold).first)), fake);
  }

  FilledButton continueButton(WidgetTester tester) => tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'));

  testWidgets('shows today with the closed windows folded into one line and the earliest open one chosen', (tester) async {
    await pump(tester);

    expect(find.text('When should we collect?'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Sun'), findsOneWidget);
    expect(find.text('Morning and Afternoon are closed for today.'), findsOneWidget);
    expect(find.bySemanticsLabel('Morning, 7 – 11 AM · Closed'), findsNothing, reason: 'no dimmed, unselectable rows');
    expect(find.bySemanticsLabel('Afternoon, 11 AM – 4 PM · Closed'), findsNothing);
    expect(find.bySemanticsLabel('Evening, 4 – 8 PM'), findsOneWidget);
    expect(find.text('Delivery'), findsOneWidget);
    expect(find.text('Sun 4 Oct, 4 – 8 PM'), findsOneWidget);
    expect(find.text('Earliest available delivery'), findsOneWidget);
    expect(continueButton(tester).onPressed, isNotNull);
  });

  testWidgets('another day lists that day\'s windows and moves delivery along', (tester) async {
    final (_, repo) = await pump(tester);

    await tester.tap(find.text('Mon'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Morning, 7 – 11 AM'), findsOneWidget);
    expect(find.text('Tue 6 Oct, 7 – 11 AM'), findsOneWidget);
    expect(repo.deliveryAsked.last, (date: '2026-10-05', slot: TimeSlot.morning));
  });

  testWidgets('tapping a window selects it, and the closed-windows line does nothing', (tester) async {
    final (container, _) = await pump(tester);
    await tester.tap(find.text('Mon'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Afternoon, 11 AM – 4 PM'));
    await tester.pumpAndSettle();
    expect(container.read(scheduleProvider).requireValue.pickup!.slot, TimeSlot.noon);
    expect(find.text('Tue 6 Oct, 4 – 8 PM'), findsOneWidget, reason: 'a pickup ending at 4 pm is delivered from 12 noon next day: the evening window');

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Morning and Afternoon are closed for today.'));
    await tester.pumpAndSettle();
    expect(container.read(scheduleProvider).requireValue.pickup!.slot, TimeSlot.evening, reason: 'still the open window');
  });

  testWidgets('a single closed window is named on its own; with all closed the windows stay listed', (tester) async {
    await pump(tester, repo: FakeScheduleRepository(closed: {(date: testToday, slot: TimeSlot.morning)}));
    expect(find.text('Morning is closed for today.'), findsOneWidget);
    expect(find.bySemanticsLabel('Afternoon, 11 AM – 4 PM'), findsOneWidget);

    final all = {for (final s in [TimeSlot.morning, TimeSlot.noon, TimeSlot.evening]) (date: testToday, slot: s)};
    await pump(tester, repo: FakeScheduleRepository(closed: all));
    // The picker opens on tomorrow now; today's closed windows are seen by going back to it.
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.textContaining('are closed for today.'), findsNothing, reason: 'nothing open: keep the full list and the notice');
    expect(find.bySemanticsLabel('Morning, 7 – 11 AM · Closed'), findsOneWidget);
  });

  testWidgets('Change opens the delivery windows; too-soon ones are dimmed and a later one can be taken', (tester) async {
    final (container, _) = await pump(tester);

    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(find.text('Delivery time'), findsOneWidget);
    expect(find.text("Your basket takes about 20 hours, so earlier windows aren't available."), findsOneWidget);
    expect(find.bySemanticsLabel('Morning, 7 – 11 AM · Too soon'), findsOneWidget);

    await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Tue')));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Afternoon, 11 AM – 4 PM'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('Delivery time'), findsNothing);
    expect(find.text('Tue 6 Oct, 11 AM – 4 PM'), findsOneWidget);
    expect(find.text('Your delivery choice'), findsOneWidget);
    expect(container.read(scheduleProvider).requireValue.deliveryIsEarliest, isFalse);
  });

  testWidgets('with today over it opens on the earliest open day, its first window chosen, and says why', (tester) async {
    final today = {for (final s in [TimeSlot.morning, TimeSlot.noon, TimeSlot.evening]) (date: testToday, slot: s)};
    final (container, _) = await pump(tester, repo: FakeScheduleRepository(closed: today));

    final schedule = container.read(scheduleProvider).requireValue;
    expect(schedule.pickupDate, '2026-10-04', reason: 'not the dead day');
    expect(schedule.pickup!.slot, TimeSlot.morning);
    expect(find.text("Today's pickups have closed."), findsOneWidget, reason: 'a caption says today was skipped');
    expect(find.text('Delivery'), findsOneWidget);
    expect(continueButton(tester).onPressed, isNotNull);
  });

  testWidgets('going back to a closed today says so, offers the earliest, and Continue waits for a choice', (tester) async {
    final today = {for (final s in [TimeSlot.morning, TimeSlot.noon, TimeSlot.evening]) (date: testToday, slot: s)};
    await pump(tester, repo: FakeScheduleRepository(closed: today));
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();

    expect(find.textContaining(keepWindowTogether("Today's pickups have closed. The earliest is Sun 4 Oct, 7 – 11 AM.")), findsOneWidget);
    expect(find.text('Delivery'), findsNothing);
    expect(continueButton(tester).onPressed, isNull);

    await tester.tap(find.text('Pick Sun, 7 – 11 AM'));
    await tester.pumpAndSettle();
    expect(find.textContaining('The earliest is'), findsNothing, reason: 'the notice gives way to a short caption');
    expect(find.text("Today's pickups have closed."), findsOneWidget);
    expect(find.text('Delivery'), findsOneWidget);
    expect(continueButton(tester).onPressed, isNotNull);
  });

  testWidgets('a failed slot list says so and Try again loads it', (tester) async {
    final repo = FakeScheduleRepository()..pickupFailure = const ApiFailure(ApiFailureKind.offline);
    await pump(tester, repo: repo);
    expect(find.text("Couldn't load pickup times"), findsOneWidget);
    expect(find.textContaining("You're offline"), findsOneWidget);
    expect(continueButton(tester).onPressed, isNull);

    repo.pickupFailure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('When should we collect?'), findsOneWidget);
    expect(continueButton(tester).onPressed, isNotNull);
  });

  testWidgets('a failed delivery list keeps the pickup and lets the customer retry', (tester) async {
    final repo = FakeScheduleRepository()..deliveryFailure = const ApiFailure(ApiFailureKind.server);
    await pump(tester, repo: repo);
    expect(find.text("Couldn't load delivery times."), findsOneWidget);
    expect(continueButton(tester).onPressed, isNull);

    repo.deliveryFailure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Sun 4 Oct, 4 – 8 PM'), findsOneWidget);
    expect(continueButton(tester).onPressed, isNotNull);
  });

  testWidgets('no windows at all offers a call', (tester) async {
    await pump(tester, repo: _Empty());
    expect(find.text('No pickup times open right now'), findsOneWidget);
    expect(find.textContaining('Call +91 79934 34932'), findsOneWidget);
  });
}

class _Empty extends FakeScheduleRepository {
  @override
  Future<List<SlotOptionDto>> pickupSlots() async => const [];
}
