import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../data/api_client.dart';
import '../../l10n/l10n.dart';

/// Promotions running now: Home's offer card, the Offers tab and the basket's "Apply a code" sheet.
final promotionsProvider = FutureProvider<List<PromotionDto>>((ref) => ref.watch(apiProvider).promotions.promotionsControllerActive());

/// "Up to ₹100 · Min. order ₹299", plus "Once per customer" when [withLimit] and "Valid till 31 Oct" when [withValidity].
String promoTerms(PromotionDto promo, {bool withValidity = false, bool withLimit = false}) => [
      if (promo.maxDiscountPaise != null) appStrings.promotionsUpTo(rupees(promo.maxDiscountPaise!)),
      if (promo.minOrderPaise > 0) appStrings.promotionsMinOrder(rupees(promo.minOrderPaise)),
      if (withLimit && promo.perCustomerLimit != null)
        appStrings.promotionsPerCustomer(promo.perCustomerLimit!.toInt()),
      if (withValidity) appStrings.promotionsValidTill(DateFormat('d MMM').format(promo.validTo.toLocal())),
    ].join(' · ');

/// The short label on an offer: "20% off" or "₹50 off".
String promoBadge(PromotionDto promo) {
  final value = promo.discountValue;
  return switch (promo.discountType) {
    DiscountType.percent => appStrings.promotionsPercentOff('${value % 1 == 0 ? value.toInt() : value}'),
    DiscountType.flat => appStrings.promotionsAmountOff(rupees(value)),
    _ => appStrings.promotionsOffer,
  };
}
