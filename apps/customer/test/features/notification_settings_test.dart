import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/notifications/notification_settings.dart';
import 'package:irondost_customer/features/notifications/notification_settings_screen.dart';

import '../helpers.dart';

class _Settings implements NotificationSettingsRepository {
  bool offers = true;
  bool loadFails = false;
  bool saveFails = false;
  Completer<void>? hold;
  final saved = <bool>[];

  @override
  Future<NotificationSettingsDto> load() async {
    if (loadFails) throw const ApiFailure(ApiFailureKind.offline);
    return NotificationSettingsDto(offers: offers, orderUpdates: true);
  }

  @override
  Future<NotificationSettingsDto> setOffers(bool value) async {
    saved.add(value);
    if (hold != null) await hold!.future;
    if (saveFails) throw const ApiFailure(ApiFailureKind.offline);
    offers = value;
    return NotificationSettingsDto(offers: offers, orderUpdates: true);
  }
}

void main() {
  Future<void> pump(WidgetTester tester, _Settings repo) async {
    await tester.pumpWidget(themed(
      const NotificationSettingsScreen(),
      overrides: [notificationSettingsRepositoryProvider.overrideWithValue(repo)],
    ));
    await tester.pumpAndSettle();
  }

  bool switchOn(WidgetTester tester) => tester.widget<Switch>(find.byKey(const Key('offers-switch'))).value;

  testWidgets('offers can be turned off and on; order updates are locked on', (tester) async {
    final repo = _Settings();
    await pump(tester, repo);

    expect(find.text('Offers and news'), findsOneWidget);
    expect(find.text('Order updates (always on)'), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget, reason: 'order updates have no switch');
    expect(switchOn(tester), isTrue);

    await tester.tap(find.byKey(const Key('offers-switch')));
    await tester.pumpAndSettle();
    expect(repo.saved, [false]);
    expect(switchOn(tester), isFalse);

    await tester.tap(find.byKey(const Key('offers-switch')));
    await tester.pumpAndSettle();
    expect(repo.saved, [false, true]);
    expect(switchOn(tester), isTrue);
  });

  testWidgets('a failed save puts the switch back and says so', (tester) async {
    final repo = _Settings()..saveFails = true;
    await pump(tester, repo);

    await tester.tap(find.byKey(const Key('offers-switch')));
    await tester.pumpAndSettle();
    expect(switchOn(tester), isTrue);
    expect(find.text("Couldn't save. Check your connection and try again."), findsOneWidget);
  });

  for (final fails in [false, true]) {
    test('leaving the screen while it saves (${fails ? 'failed' : 'saved'}) is harmless', () async {
      final repo = _Settings()..hold = Completer<void>()..saveFails = fails;
      final c = ProviderContainer(overrides: [notificationSettingsRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(c.dispose);
      final sub = c.listen(notificationSettingsProvider, (_, _) {});
      await c.read(notificationSettingsProvider.future);
      final notifier = c.read(notificationSettingsProvider.notifier);

      final saving = notifier.setOffers(false);
      sub.close(); // the screen goes away; the autoDispose provider is disposed
      await Future<void>.delayed(Duration.zero);
      repo.hold!.complete();

      expect(await saving, !fails);
      expect(repo.saved, [false]);
    });
  }

  testWidgets('a failed load can be retried', (tester) async {
    final repo = _Settings()..loadFails = true..offers = false;
    await pump(tester, repo);
    expect(find.text("Couldn't load your settings"), findsOneWidget);

    repo.loadFails = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(switchOn(tester), isFalse);
  });
}
