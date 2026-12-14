import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// The admin app is English only (owner decision, 9 Dec 2026).
const Locale englishLocale = Locale('en', 'IN');

const List<Locale> supportedAppLocales = [englishLocale];

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
