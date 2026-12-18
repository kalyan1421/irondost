import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../data/api_client.dart';
import '../../l10n/l10n.dart';

/// Promotions running now: Home's offer card, the Offers tab and the basket's "Apply a code" sheet.
final promotionsProvider = FutureProvider<List<PromotionDto>>((ref) => ref.watch(apiProvider).promotions.promotionsControllerActive());

/// "Up to ₹100 · Min. order ₹299", plus "Once per customer" when [withLimit] and "Valid till 31 Oct" when [withValidity].
/// The minimum is left out when the title already names it ("Your ₹500+ order is 10% off"), and the end date gets its
/// year when it is not this year's.
String promoTerms(PromotionDto promo, {bool withValidity = false, bool withLimit = false, DateTime? now}) {
  final minimum = rupees(promo.minOrderPaise);
  final titleSaysMinimum = RegExp('${RegExp.escape(minimum)}(?![\\d,])').hasMatch(promo.title);
  final end = promo.validTo.toLocal();
  final sameYear = end.year == (now ?? DateTime.now()).year;
  return [
    if (promo.maxDiscountPaise != null) appStrings.promotionsUpTo(rupees(promo.maxDiscountPaise!)),
    if (promo.minOrderPaise > 0 && !titleSaysMinimum) appStrings.promotionsMinOrder(minimum),
    if (withLimit && promo.perCustomerLimit != null) appStrings.promotionsPerCustomer(promo.perCustomerLimit!.toInt()),
    if (withValidity) appStrings.promotionsValidTill(DateFormat(sameYear ? 'd MMM' : 'd MMM y').format(end)),
  ].join(' · ');
}

/// The short label on an offer: "20% off" or "₹50 off".
String promoBadge(PromotionDto promo) {
  final value = promo.discountValue;
  return switch (promo.discountType) {
    DiscountType.percent => appStrings.promotionsPercentOff('${value % 1 == 0 ? value.toInt() : value}'),
    DiscountType.flat => appStrings.promotionsAmountOff(rupees(value)),
    _ => appStrings.promotionsOffer,
  };
}
