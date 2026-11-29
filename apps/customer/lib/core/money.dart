import 'package:intl/intl.dart';

import '../l10n/l10n.dart';

final _whole = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
final _paise = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

/// Paise → "₹15", "₹1,250", "₹12.50" (decimals only when there are paise).
String rupees(num paise) {
  final amount = paise / 100;
  return paise % 100 == 0 ? _whole.format(amount) : _paise.format(amount);
}

/// The travel charge as a bill line shows it: the amount, or "Free" when there is none.
String travelChargeLabel(num paise) => paise == 0 ? appStrings.commonFree : rupees(paise);
