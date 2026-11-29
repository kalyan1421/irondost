import 'dart:async';

import 'package:dio/dio.dart';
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
    } on DioException catch (e) {
      throw ApiFailure.from(e);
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

  /// After an order has been placed with it.
  void clear() {
    state = null;
    unawaited(ref.read(sharedPreferencesProvider).remove(_referralKey));
  }
}

/// Why a friend's code did not apply, in the customer's words. Null when it applied (or none was sent).
String? referralErrorText(QuoteDtoReferralError? error) => switch (error) {
      null => null,
      QuoteDtoReferralError.referralNotFound => appStrings.referralNotFound,
      QuoteDtoReferralError.referralSelf => appStrings.referralSelf,
      QuoteDtoReferralError.referralNotFirstOrder => appStrings.referralNotFirstOrder,
      QuoteDtoReferralError.referralPhoneUsed => appStrings.referralPhoneUsed,
      QuoteDtoReferralError.$unknown => appStrings.referralUnknown,
    };
