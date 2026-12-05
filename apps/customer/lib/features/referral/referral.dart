import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/api_client.dart';
import '../../l10n/l10n.dart';
import '../basket/basket.dart';

/// The customer's own invite: their code, the link to share, and the rewards earned so far.
abstract class ReferralRepository {
  Future<MyReferralDto> mine();
}

class ApiReferralRepository implements ReferralRepository {
  ApiReferralRepository(this._api);
  final IronDostApi _api;

  @override
  Future<MyReferralDto> mine() async {
    try {
      return await _api.me.myReferralControllerMine();
    } catch (e, st) {
      // Anything, not only Dio: a body the generated client cannot parse must still reach the UI as an ApiFailure.
      Error.throwWithStackTrace(ApiFailure.from(e), st);
    }
  }
}

final referralRepositoryProvider = Provider<ReferralRepository>((ref) => ApiReferralRepository(ref.watch(apiProvider)));

/// The signed-in customer's invite code and how many friends have used it. The API makes the code the first time.
final myReferralProvider = FutureProvider.autoDispose<MyReferralDto>((ref) => ref.read(referralRepositoryProvider).mine());

/// Opens the phone's share sheet with [text]. share_plus in the app; a recorder in tests.
final referralSharerProvider = Provider<Future<void> Function(String text)>(
  (_) => (text) => SharePlus.instance.share(ShareParams(text: text)),
);

// ── A friend's code ────────────────────────────────────────────────────────

const _referralKey = 'referral.code.v1';

/// The friend's code from the last irondost.in/r/<code> link. Checkout sends it with the quote and the order, and
/// forgets it once an order has been placed.
final referralCodeProvider = NotifierProvider<ReferralCode, String?>(ReferralCode.new);

class ReferralCode extends Notifier<String?> {
  @override
  String? build() => ref.read(sharedPreferencesProvider).getString(_referralKey);

  void save(String code) {
    final clean = code.trim().toUpperCase();
    if (clean.isEmpty || clean.length > 32 || !RegExp(r'^[A-Z0-9_-]+$').hasMatch(clean)) return;
    state = clean;
    unawaited(ref.read(sharedPreferencesProvider).setString(_referralKey, clean));
  }

  /// After an order has been placed with it, or on sign-out.
  void clear() {
    state = null;
    ref.read(referralRejectionProvider.notifier).set(null);
    unawaited(ref.read(sharedPreferencesProvider).remove(_referralKey));
  }

  /// The quote said [code] can never apply: forget it, and say why once (in this visit's bills).
  void reject(String code, QuoteDtoReferralError error) {
    if (state != code) return;
    state = null;
    ref.read(referralRejectionProvider.notifier).set(error);
    unawaited(ref.read(sharedPreferencesProvider).remove(_referralKey));
  }
}

/// Errors that sending the same code again can never fix.
bool isFinalReferralError(QuoteDtoReferralError? e) =>
    e == QuoteDtoReferralError.referralNotFound ||
    e == QuoteDtoReferralError.referralSelf ||
    e == QuoteDtoReferralError.referralNotFirstOrder ||
    e == QuoteDtoReferralError.referralPhoneUsed;

/// Why the last friend's code was dropped, kept in memory only so the bill says it once rather than on every basket.
final referralRejectionProvider = NotifierProvider<ReferralRejection, QuoteDtoReferralError?>(ReferralRejection.new);

class ReferralRejection extends Notifier<QuoteDtoReferralError?> {
  @override
  QuoteDtoReferralError? build() => null;

  void set(QuoteDtoReferralError? error) => state = error;
}

/// Why a friend's code did not apply, in the customer's words. Null when it applied (or none was sent).
String? referralErrorText(QuoteDtoReferralError? error) => switch (error) {
      null => null,
      QuoteDtoReferralError.referralNotFound => appStrings.referralNotFound,
      QuoteDtoReferralError.referralSelf => appStrings.referralSelf,
      QuoteDtoReferralError.referralNotFirstOrder => appStrings.referralNotFirstOrder,
      QuoteDtoReferralError.referralPhoneUsed => appStrings.referralPhoneUsed,
      QuoteDtoReferralErrorUnknown(:final rawValue) when rawValue.isEmpty => null,
      _ => appStrings.referralUnknown,
    };
