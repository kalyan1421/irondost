import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/basket/basket.dart' show sharedPreferencesProvider;
import 'app_localizations.dart';

export 'app_localizations.dart';

/// The languages the app speaks: English (India) and Telugu (India).
const supportedAppLocales = [Locale('en', 'IN'), Locale('te', 'IN')];

extension L10nContext on BuildContext {
  /// The app's words in the current language. Widgets that use it rebuild when the language changes.
  AppLocalizations get l10n => AppLocalizations.of(this);
}

AppLocalizations _current = lookupAppLocalizations(const Locale('en'));

/// The app's words for code that has no [BuildContext]: the text helpers in `core/` and controllers.
/// [LocaleSync] keeps it in step with the language on screen; before the first frame (and in plain unit tests) it is
/// English.
AppLocalizations get appStrings => _current;

/// Wraps the app (or a test's screen) below [Localizations]: points [appStrings] and `intl`'s default locale at the
/// language in use, and rebuilds everything below when the language changes, so text from [appStrings] changes too.
class LocaleSync extends StatelessWidget {
  const LocaleSync({super.key, required this.child});

  final Widget child;

  /// For `MaterialApp.builder`.
  static Widget builder(BuildContext context, Widget? child) => LocaleSync(child: child ?? const SizedBox.shrink());

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    _current = AppLocalizations.of(context);
    // Dates ("Sat 3 Oct") follow the language. English keeps intl's own default, as before Telugu existed.
    Intl.defaultLocale = locale.languageCode == 'te' ? 'te' : null;
    return KeyedSubtree(key: ValueKey(locale.languageCode), child: child);
  }
}

const _localeKey = 'app_locale';

/// The language the customer picked in Account → Language, or null to follow the phone's language.
final localeProvider = NotifierProvider<LocaleController, Locale?>(LocaleController.new);

class LocaleController extends Notifier<Locale?> {
  @override
  Locale? build() {
    final code = _prefs?.getString(_localeKey);
    return supportedAppLocales.where((l) => l.languageCode == code).firstOrNull;
  }

  /// Shared preferences, or null where none were opened (some tests): the choice then lasts until the app closes.
  SharedPreferences? get _prefs {
    try {
      return ref.read(sharedPreferencesProvider);
    } catch (_) {
      return null;
    }
  }

  Future<void> choose(Locale locale) async {
    state = locale;
    await _prefs?.setString(_localeKey, locale.languageCode);
  }
}
