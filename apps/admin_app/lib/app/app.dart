import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/dismiss_keyboard.dart';
import '../design/theme.dart';
import '../l10n/l10n.dart';
import 'router.dart';

class IronDostAdminApp extends ConsumerWidget {
  const IronDostAdminApp({
    super.key,
    this.font = plainFont,
    this.themeMode = ThemeMode.system,
  });

  final FontResolver font;
  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'IronDost Admin',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light, font: font),
      darkTheme: buildTheme(Brightness.dark, font: font),
      themeMode: themeMode,
      routerConfig: ref.watch(routerProvider),
      locale: englishLocale,
      supportedLocales: supportedAppLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) =>
          DismissKeyboardOnTap(child: child ?? const SizedBox.shrink()),
    );
  }
}
