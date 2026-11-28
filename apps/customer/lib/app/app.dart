import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design/theme.dart';
import '../features/analytics/analytics.dart';
import '../l10n/l10n.dart';
import 'links.dart';
import 'router.dart';

class IronDostApp extends ConsumerWidget {
  const IronDostApp({super.key, this.font = plainFont});

  /// Tests pass [plainFont] so no fonts are downloaded.
  final FontResolver font;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // For the whole life of the app: website links, and "app opened" with where the install came from.
    ref
      ..watch(deepLinkListenerProvider)
      ..watch(appOpenAnalyticsProvider);
    return MaterialApp.router(
      title: 'IronDost',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light, font: font),
      darkTheme: buildTheme(Brightness.dark, font: font),
      themeMode: ThemeMode.system,
      routerConfig: ref.watch(routerProvider),
      // The customer's choice from Account → Language; null follows the phone (Telugu phones get Telugu, the rest English).
      locale: ref.watch(localeProvider),
      supportedLocales: supportedAppLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: LocaleSync.builder,
    );
  }
}
