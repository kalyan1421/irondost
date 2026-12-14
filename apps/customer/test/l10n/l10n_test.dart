import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/design/theme.dart';
import 'package:irondost_customer/features/account/language_screen.dart';
import 'package:irondost_customer/features/basket/basket.dart';
import 'package:irondost_customer/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../tool/hardcoded_strings.dart';
import '../helpers.dart';

Map<String, Object?> _arb(String name) => (jsonDecode(File('lib/l10n/$name').readAsStringSync()) as Map).cast<String, Object?>();

/// `{amount}`, `{count}` ... the names a message fills in: `{name}`, or `{name, plural|select, ...}`. Words inside a
/// plural branch (`=1{Refund}`) are not names: a name follows `{` that is not preceded by a branch selector.
Set<String> _placeholders(String message) =>
    RegExp(r'(?<![=\w]\d*|other|one|few|many|two|zero)\{([A-Za-z]\w*)(?=[,}])').allMatches(message).map((m) => m[1]!).toSet();

void main() {
  final en = _arb('app_en.arb');
  final te = _arb('app_te.arb');
  final keys = en.keys.where((k) => !k.startsWith('@')).toList();

  test('every English message has a Telugu one', () {
    expect(keys.where((k) => !te.containsKey(k)).toList(), isEmpty);
    expect(te.keys.where((k) => !k.startsWith('@') && !en.containsKey(k)).toList(), isEmpty, reason: 'Telugu keys with no English');
  });

  test('Telugu fills in the same amounts, counts and dates', () {
    final mismatched = [
      for (final k in keys)
        if (!_placeholders(en[k]! as String).containsAll(_placeholders(te[k]! as String)) ||
            !_placeholders(te[k]! as String).containsAll(_placeholders(en[k]! as String)))
          '$k: ${en[k]} → ${te[k]}',
    ];
    expect(mismatched, isEmpty);
  });

  test('Telugu is actually translated', () {
    // Messages that read the same in both: names, symbols, and the language names themselves.
    final sameOnPurpose = RegExp(r'^[^A-Za-z]*$|^(IronDost|English|తెలుగు|AM|PM|OTP|UPI|WhatsApp|Google|Razorpay)$');
    final untranslated = [for (final k in keys) if (en[k] == te[k] && !sameOnPurpose.hasMatch(en[k]! as String)) '$k: ${en[k]}'];
    expect(untranslated, isEmpty);
  });

  test('no hard-coded user strings are left in lib/features or lib/design', () {
    expect(findHardcodedStrings(const ['lib/features', 'lib/design']), isEmpty);
  });

  test('no English or Telugu message value mentions a delivery partner', () {
    final enPartner = RegExp(r'partner', caseSensitive: false);
    final tePartner = RegExp(r'partner|పార్ట్‌నర్|పార్ట్నర్', caseSensitive: false);
    final offendingEn = [
      for (final k in keys)
        if (enPartner.hasMatch(en[k]! as String)) '$k: ${en[k]}',
    ];
    final offendingTe = [
      for (final k in keys)
        if (tePartner.hasMatch(te[k]! as String)) '$k: ${te[k]}',
    ];
    expect(offendingEn, isEmpty);
    expect(offendingTe, isEmpty);
  });

  testWidgets('Account → Language switches the app to Telugu and remembers it', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);
    final router = testRouter({Routes.language: () => const LanguageScreen()}, initial: Routes.language);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) => MaterialApp.router(
            theme: buildTheme(Brightness.light, font: plainFont),
            routerConfig: router,
            locale: ref.watch(localeProvider) ?? english,
            supportedLocales: supportedAppLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: LocaleSync.builder,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);
    expect(appStrings.languageTitle, 'Language');

    await tester.tap(find.text('తెలుగు'));
    await tester.pumpAndSettle();
    expect(find.text('భాష'), findsOneWidget);
    expect(appStrings.languageTitle, 'భాష', reason: 'code without a BuildContext follows the language too');
    expect(prefs.getString('app_locale'), 'te');

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);
    expect(prefs.getString('app_locale'), 'en');
  });

  test('a saved choice is used at the next start', () async {
    SharedPreferences.setMockInitialValues({'app_locale': 'te'});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);
    expect(container.read(localeProvider), const Locale('te', 'IN'));
  });

  test('with nothing saved, the phone decides', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);
    expect(container.read(localeProvider), isNull);
  });
}
