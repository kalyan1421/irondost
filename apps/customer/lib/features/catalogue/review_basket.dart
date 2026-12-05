import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../auth/session.dart';

/// The price list's "review basket" button. A guest browsing prices signs in first; the basket is kept for after.
void reviewBasket(BuildContext context, WidgetRef ref) {
  if (ref.read(sessionProvider).value is SignedIn) {
    context.go(Routes.basket);
  } else {
    context.push(Routes.login);
  }
}
