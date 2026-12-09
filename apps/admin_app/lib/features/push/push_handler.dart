import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router.dart';
import '../auth/auth_repository.dart';
import 'device_registrar.dart';
import 'push_source.dart';

final RegExp _safeOrderIdPattern = RegExp(r'^[A-Za-z0-9_-]{1,128}$');

/// Resolves the target route when a staff member taps a notification.
/// Returns `/orders/<orderId>` when a safe `orderId` is present, or `null` otherwise.
String? routeForAdminPush(PushMessage message) {
  final orderId = message.orderId?.trim();
  if (orderId == null || !_safeOrderIdPattern.hasMatch(orderId)) {
    return null;
  }
  return AdminRoutes.orderDetail(orderId);
}

/// Holds a pending route from a tapped notification until the signed-in shell navigates to it.
final pushTapProvider = NotifierProvider<PushTapNotifier, String?>(
  PushTapNotifier.new,
);

class PushTapNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void open(String route) => state = route;

  void clear() => state = null;
}

/// Tracks whether the cold-start `getInitialMessage()` push has already been consumed in this process.
final _initialPushConsumedProvider =
    NotifierProvider<_InitialPushConsumed, bool>(_InitialPushConsumed.new);

class _InitialPushConsumed extends Notifier<bool> {
  @override
  bool build() => false;

  bool consumeOnce() {
    if (state) return false;
    state = true;
    return true;
  }
}

/// Coordinates post-sign-in permission/device registration and notification-tap deep linking.
/// Watched from [AdminShell] so it runs only while an admin is signed in.
final pushCoordinatorProvider = Provider<void>((ref) {
  final user = ref.watch(currentAdminUserProvider);
  if (user == null) return;

  final source = ref.watch(pushSourceProvider);
  final registrar = ref.watch(deviceRegistrarProvider);

  unawaited(registrar.activateForSignedInAdmin());

  final openedSub = source.opened.listen((message) {
    final route = routeForAdminPush(message);
    if (route != null && ref.mounted) {
      ref.read(pushTapProvider.notifier).open(route);
    }
  });

  ref.onDispose(openedSub.cancel);

  unawaited(
    source.launchedBy().then((message) {
      if (message == null || !ref.mounted) return;
      final shouldConsume = ref
          .read(_initialPushConsumedProvider.notifier)
          .consumeOnce();
      if (!shouldConsume) return;
      final route = routeForAdminPush(message);
      if (route != null) {
        ref.read(pushTapProvider.notifier).open(route);
      }
    }, onError: (_) {}),
  );
});
