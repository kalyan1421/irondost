import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/links.dart';
import '../../app/routes.dart';
import '../auth/session.dart';
import '../basket/basket.dart';
import '../push/push_handler.dart';

/// The signed-in customer's id in [session], or null when nobody is signed in.
String? customerIdOf(Session? session) => switch (session) {
  SignedIn(:final profile) => profile.id,
  _ => null,
};

/// The signed-in customer's id, or null when nobody is signed in.
String? signedInCustomerId(Ref ref) => customerIdOf(ref.read(sessionProvider).value);

/// Remembers an in-flight Razorpay checkout so if Android kills IronDost while the customer is in a UPI app,
/// the next launch checks the order instead of dropping them silently on Home.
class PendingPaymentStore {
  const PendingPaymentStore(this._prefs);

  static const _key = 'pending_payment_v1';
  static const _maxAge = Duration(minutes: 30);

  final SharedPreferences _prefs;

  void save(String orderId, {required String customerId, bool due = false, DateTime? now}) {
    final encoded = jsonEncode({
      'orderId': orderId,
      'customerId': customerId,
      'due': due,
      'at': (now ?? DateTime.now()).millisecondsSinceEpoch,
    });
    unawaited(_prefs.setString(_key, encoded));
  }

  ({String orderId, bool due})? read({required String customerId, DateTime? now}) {
    final raw = _prefs.getString(_key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        clear();
        return null;
      }
      final map = decoded.cast<String, Object?>();
      final orderId = map['orderId'];
      final storedCustomer = map['customerId'];
      final due = map['due'];
      final at = map['at'];
      if (orderId is! String ||
          orderId.isEmpty ||
          storedCustomer is! String ||
          storedCustomer.isEmpty ||
          storedCustomer != customerId ||
          due is! bool? ||
          at is! int) {
        clear();
        return null;
      }
      final age = (now ?? DateTime.now()).millisecondsSinceEpoch - at;
      if (age > _maxAge.inMilliseconds) {
        clear();
        return null;
      }
      return (orderId: orderId, due: due ?? false);
    } on Object {
      clear();
      return null;
    }
  }

  void clear() {
    unawaited(_prefs.remove(_key));
  }
}

final pendingPaymentStoreProvider = Provider<PendingPaymentStore>((ref) => PendingPaymentStore(ref.watch(sharedPreferencesProvider)));

/// Wraps the signed-in shell so an interrupted payment is resumed once per app run after the first frame.
class ResumePendingPayment extends ConsumerStatefulWidget {
  const ResumePendingPayment({super.key, required this.child});

  final Widget child;

  @visibleForTesting
  static void debugReset() => _ResumePendingPaymentState._checked = false;

  @override
  ConsumerState<ResumePendingPayment> createState() => _ResumePendingPaymentState();
}

class _ResumePendingPaymentState extends ConsumerState<ResumePendingPayment> {
  static bool _checked = false;

  /// True once a website link or tapped notification has asked to navigate, even if the shell clears
  /// [pendingLinkProvider] or [pushTapProvider] before [_check] runs.
  bool _suppressedByTarget = false;

  void _scheduleCheck() {
    if (_checked) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_check()));
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _check() async {
    if (_checked || !mounted) return;
    final customerId = customerIdOf(ref.read(sessionProvider).value);
    if (customerId == null) return;
    _checked = true;

    // A website link or notification tap wins on a cold start; leave the marker so it expires on its own.
    if (_suppressedByTarget || ref.read(pendingLinkProvider) != null) return;

    final pending = ref.read(pendingPaymentStoreProvider).read(customerId: customerId);
    if (pending == null) return;

    final launchedByPush = await _launchedByPush();
    if (!mounted || launchedByPush) return;
    if (_suppressedByTarget || ref.read(pushTapProvider) != null || ref.read(pendingLinkProvider) != null) return;
    if (customerIdOf(ref.read(sessionProvider).value) != customerId) return;

    final current = ref.read(pendingPaymentStoreProvider).read(customerId: customerId);
    if (current != null) {
      unawaited(context.push(Routes.pay(current.orderId, due: current.due, resume: true)));
    }
  }

  Future<bool> _launchedByPush() async {
    try {
      final message = await ref
          .read(launchPushProvider.future)
          .timeout(const Duration(seconds: 2), onTimeout: () => null);
      return message != null;
    } on Object {
      return false;
    }
  }

  @override
  void initState() {
    super.initState();
    if (ref.read(pendingLinkProvider) != null || ref.read(pushTapProvider) != null) {
      _suppressedByTarget = true;
    }
    _scheduleCheck();
  }

  @override
  Widget build(BuildContext context) {
    if (ref.read(pendingLinkProvider) != null || ref.read(pushTapProvider) != null) {
      _suppressedByTarget = true;
    }
    ref
      ..listen(pendingLinkProvider, (_, next) {
        if (next != null) _suppressedByTarget = true;
      })
      ..listen(pushTapProvider, (_, next) {
        if (next != null) _suppressedByTarget = true;
      })
      ..listen(sessionProvider, (_, next) {
        if (!_checked && next.value is SignedIn) _scheduleCheck();
      });
    return widget.child;
  }
}
