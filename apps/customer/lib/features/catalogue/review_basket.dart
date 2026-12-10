import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../auth/session.dart';

/// Passed to the sign-in route when a guest taps Review basket.
const fromBasketSignIn = 'from-basket';

/// The price list's "review basket" button. A guest browsing prices signs in first; the basket is kept for after.
void reviewBasket(BuildContext context, WidgetRef ref) {
  if (ref.read(sessionProvider).value is SignedIn) {
    context.go(Routes.basket);
  } else {
    // Tell the phone screen why it is there: a guest with a basket needs to sign in to book.
    context.push(Routes.login, extra: fromBasketSignIn);
  }
}
