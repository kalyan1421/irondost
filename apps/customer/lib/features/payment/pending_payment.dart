import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/routes.dart';
import '../basket/basket.dart';

/// Remembers an in-flight Razorpay checkout so if Android kills IronDost while the customer is in a UPI app,
/// the next launch checks the order instead of dropping them silently on Home.
class PendingPaymentStore {
  const PendingPaymentStore(this._prefs);

  static const _key = 'pending_payment_v1';
  static const _maxAge = Duration(minutes: 30);

  final SharedPreferences _prefs;

  void save(String orderId, {DateTime? now}) {
    final encoded = jsonEncode({
      'orderId': orderId,
      'at': (now ?? DateTime.now()).millisecondsSinceEpoch,
    });
    unawaited(_prefs.setString(_key, encoded));
  }

  String? read({DateTime? now}) {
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
      final at = map['at'];
      if (orderId is! String || orderId.isEmpty || at is! int) {
        clear();
        return null;
      }
      final age = (now ?? DateTime.now()).millisecondsSinceEpoch - at;
      if (age > _maxAge.inMilliseconds) {
        clear();
        return null;
      }
      return orderId;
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

  @override
  void initState() {
    super.initState();
    if (_checked) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_checked || !mounted) return;
      _checked = true;
      final orderId = ref.read(pendingPaymentStoreProvider).read();
      if (orderId != null) {
        unawaited(context.push(Routes.pay(orderId, resume: true)));
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
