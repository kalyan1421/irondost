import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../basket/basket.dart' show sharedPreferencesProvider;
import 'session.dart';

/// Whether the signed-in customer has been asked for a mobile number right after signing in: they added one, or said
/// "Not now". Kept on the phone per customer, so it is asked once. Checkout still asks before an order without one.
final phoneAskedProvider = NotifierProvider<PhoneAsked, bool>(PhoneAsked.new);

class PhoneAsked extends Notifier<bool> {
  static const _key = 'setup.phone.asked.v1';

  @override
  bool build() {
    final userId = ref.watch(signedInUserIdProvider);
    return userId != null && ref.read(sharedPreferencesProvider).getString(_key) == userId;
  }

  void markAsked() {
    final userId = ref.read(signedInUserIdProvider);
    if (userId == null) return;
    unawaited(ref.read(sharedPreferencesProvider).setString(_key, userId));
    state = true;
  }
}
