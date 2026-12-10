import '../../core/format.dart';
import '../../core/storefront_input.dart';
import '../../data/api_client.dart';
import '../../l10n/l10n.dart';

final RegExp _promoCodePattern = RegExp(r'^[A-Z0-9]{3,20}$');
final RegExp _bannerLinkRoutePattern = RegExp(r'^/[A-Za-z0-9\-._~/?=&%]*$');

/// Validates a coupon code (`3..20` uppercase ASCII letters or digits, no spaces).
bool isValidPromotionCode(String raw) {
  return _promoCodePattern.hasMatch(raw);
}

/// Validates an optional banner link (`/offers` app route or `https://...` URL).
bool isValidOptionalBannerLink(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return true;
  if (_bannerLinkRoutePattern.hasMatch(trimmed)) {
    return !trimmed.startsWith('//');
  }
  final uri = Uri.tryParse(trimmed);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

/// Lifecycle state of a promotion at a given instant, matching web `promotionState()`.
enum PromotionLifecycleState { live, scheduled, expired, depleted, off }

PromotionLifecycleState promotionLifecycleState(
  PromotionDto promo,
  DateTime nowUtc,
) {
  if (!promo.isActive) return PromotionLifecycleState.off;
  if (promo.validTo.isBefore(nowUtc)) return PromotionLifecycleState.expired;
  if (promo.validFrom.isAfter(nowUtc)) return PromotionLifecycleState.scheduled;
  if (promo.maxRedemptions != null &&
      promo.redemptions >= promo.maxRedemptions!) {
    return PromotionLifecycleState.depleted;
  }
  return PromotionLifecycleState.live;
}

/// Default IST validity window for a new promotion: 00:00 today through 23:59 in 30 days.
({String validFromIst, String validToIst}) defaultPromotionIstWindow(
  DateTime nowUtc,
) {
  final istNow = toIst(nowUtc);
  final startIstWall = DateTime.utc(istNow.year, istNow.month, istNow.day);
  final endIstWall = startIstWall.add(
    const Duration(days: 30, hours: 23, minutes: 59),
  );
  const offset = Duration(hours: 5, minutes: 30);
  return (
    validFromIst: formatUtcAsIstInput(startIstWall.subtract(offset)),
    validToIst: formatUtcAsIstInput(endIstWall.subtract(offset)),
  );
}

/// Human summary of a promotion's discount (`"20% off up to ₹100"` or `"₹50 off"`).
String promotionDiscountSummary(PromotionDto promo, AppLocalizations l10n) {
  if (promo.discountType == DiscountType.percent) {
    final pct = promo.discountValue.toInt().toString();
    final cap = promo.maxDiscountPaise;
    if (cap != null && cap > 0) {
      return l10n.promoDiscountPercentCappedSummary(pct, formatRupees(cap));
    }
    return l10n.promoDiscountPercentSummary(pct);
  }
  return l10n.promoDiscountFlatSummary(formatRupees(promo.discountValue));
}
