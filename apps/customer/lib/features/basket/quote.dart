import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../data/api_client.dart';
import '../../l10n/l10n.dart';
import '../orders/dues.dart';
import '../referral/referral.dart';
import '../schedule/express.dart';
import 'basket.dart';

/// The server's price for a basket. The API is the only source of truth for totals, discounts and
/// delivery fees; the app never adds them up itself.
abstract class QuoteRepository {
  /// [referralCode] is a friend's code from an invite link: ₹50 off a first order. An unusable one never fails the
  /// quote; the quote says why in `referralError`.
  /// With [express] the basket is priced as Express (the Express charge is in the total).
  Future<QuoteDto> quote(List<OrderLineInput> items, String? promoCode, {String? referralCode, bool express = false});
}

class ApiQuoteRepository implements QuoteRepository {
  ApiQuoteRepository(this._api);
  final IronDostApi _api;

  @override
  Future<QuoteDto> quote(List<OrderLineInput> items, String? promoCode, {String? referralCode, bool express = false}) async {
    try {
      return await _api.orders.ordersControllerQuote(
        body: QuoteRequestDto(items: items, promoCode: promoCode, referralCode: referralCode, express: express),
      );
    } catch (e, st) {
      // Anything, not only Dio: a body the generated client cannot parse must still reach the UI as an ApiFailure.
      Error.throwWithStackTrace(ApiFailure.from(e), st);
    }
  }
}

final quoteRepositoryProvider = Provider<QuoteRepository>((ref) => ApiQuoteRepository(ref.watch(apiProvider)));

/// A burst of stepper taps sends one request.
const quoteDebounce = Duration(milliseconds: 300);

/// The quote for what is in the basket now; null while the basket is empty.
///
/// A change to the basket (or a friend's code arriving) restarts it. While it reloads the screen keeps showing the previous
/// quote, dimmed. If the API says an item is gone, the item leaves the basket and the quote reruns.
final quoteProvider = FutureProvider.autoDispose<QuoteDto?>((ref) async {
  final basket = ref.watch(basketProvider);
  final referralCode = ref.watch(referralCodeProvider);
  final express = ref.watch(isExpressProvider);
  if (basket.isEmpty) return null;

  var superseded = false;
  ref.onDispose(() => superseded = true);
  await Future<void>.delayed(quoteDebounce);
  if (superseded) return null;

  try {
    final quote = await ref.read(quoteRepositoryProvider).quote(basket.items, basket.promoCode, referralCode: referralCode, express: express);
    // A code that can never apply is dropped after this quote; the bill says why once (see referralRejectionProvider).
    if (referralCode != null && !superseded && isFinalReferralError(quote.referralError)) {
      ref.read(referralCodeProvider.notifier).reject(referralCode, quote.referralError!);
    }
    return quote;
  } on ApiFailure catch (e) {
    final gone = e.details?['catalogItemIds'];
    if (e.code == 'ITEM_UNAVAILABLE' && gone is List) {
      for (final id in gone) {
        ref.read(basketProvider.notifier).delete('$id');
      }
      return null;
    }
    // Unpaid dues: the basket says so and offers Pay now; there is no quote to show until they are paid.
    if (DuesBlock.fromFailure(e) case final block?) {
      ref.read(serverDuesBlockProvider.notifier).set(block);
      return null;
    }
    // Express was switched off (or a service stopped allowing it) since the app loaded: book as standard instead.
    if (e.code == 'EXPRESS_NOT_AVAILABLE' && express) {
      ref.read(expressChoiceProvider.notifier).clear();
      return null;
    }
    rethrow;
  }
});

/// Why a promo code did not apply, in the customer's words. Null when it applied (or none was tried).
String? promoErrorText(QuoteDtoPromoError? error, {num? shortfallPaise}) => switch (error) {
      null => null,
      QuoteDtoPromoError.promoNotFound => appStrings.quotePromoNotFound,
      QuoteDtoPromoError.promoExpired => appStrings.quotePromoExpired,
      QuoteDtoPromoError.promoLimitReached => appStrings.quotePromoLimitReached,
      QuoteDtoPromoError.promoMinOrder =>
        shortfallPaise == null ? appStrings.quotePromoBelowMin : appStrings.quotePromoAddMore(rupees(shortfallPaise)),
      QuoteDtoPromoError.$unknown => appStrings.quotePromoUnusable,
    };
