import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/links.dart';
import '../../app/routes.dart';
import '../../data/api_client.dart';
import '../basket/basket.dart';
import '../issues/issues.dart';
import '../notifications/notifications.dart';
import '../orders/dues.dart';
import '../orders/order_repository.dart';
import '../orders/orders_list.dart';
import 'device_registrar.dart';
import 'live_progress.dart';
import 'push_source.dart';

/// Where tapping a notification should go: the campaign's `link` (an in-app route, or an `https://` page for the
/// browser), else its report, its order, the offers, else the inbox.
String routeForPush(PushMessage m) {
  final link = resolveLink(m.data['link']);
  if (link is AppLink) return link.route;
  if (link is WebLink) return link.uri.toString();
  // Ids that do not look like the API's are ignored, so a malformed push cannot open an odd path.
  final issueId = m.data['issueId'];
  if (Routes.isEntityId(issueId)) return Routes.issue(issueId!);
  final orderId = m.orderId;
  if (Routes.isEntityId(orderId)) return Routes.order(orderId!);
  if (m.type.contains('offer') || m.type.contains('promo')) return Routes.offers;
  return Routes.notifications;
}

/// [routeForPush] for a tapped notification, keeping what its link carried (source, campaign, a friend's code) the
/// way the inbox does.
String _openedRoute(Ref ref, PushMessage m) => openedPushRoute(ref.read(linkOpenerProvider), m);

/// The same for any tap (the in-app banner too): captures the link's source, campaign or friend's code via [opener].
String openedPushRoute(LinkOpener opener, PushMessage m) {
  if (resolveLink(m.data['link']) case final AppLink link) opener.capture(link);
  return routeForPush(m);
}

/// A push that arrived while the app was open, to be shown as a banner. Null when none is showing.
final inAppPushProvider = NotifierProvider<InAppPush, PushMessage?>(InAppPush.new);

class InAppPush extends Notifier<PushMessage?> {
  @override
  PushMessage? build() => null;

  void show(PushMessage m) => state = m;

  /// The banner was handed to the screen; nothing is waiting.
  void clear() => state = null;
}

/// What a tapped notification asks the app to open. The shell turns it into navigation.
final pushTapProvider = NotifierProvider<PushTap, String?>(PushTap.new);

class PushTap extends Notifier<String?> {
  @override
  String? build() => null;

  void open(String route) => state = route;
  void done() => state = null;
}

/// The notification that launched the app, asked from the platform only once.
final launchPushProvider = FutureProvider<PushMessage?>((ref) => ref.watch(pushSourceProvider).launchedBy());

/// Listens for pushes while the signed-in tabs are on screen: an arriving one refreshes the inbox and
/// the order it is about and is offered as a banner; a tapped one opens where it points. Watch it from the shell.
final pushHandlerProvider = Provider<void>((ref) {
  final source = ref.watch(pushSourceProvider);
  final progress = ref.watch(orderProgressDisplayProvider);

  final subs = <StreamSubscription<PushMessage>>[
    source.foreground.listen((m) {
      ref.invalidate(notificationsProvider);
      ref.invalidate(issuesProvider);
      final issueId = m.data['issueId'];
      if (issueId != null) ref.invalidate(issueProvider(issueId));
      final id = m.orderId;
      if (id != null) {
        ref.invalidate(orderProvider(id));
        ref.invalidate(ordersListProvider(Scope.active));
      }
      // Money owed changed (a reminder, a payment taken at the door or the shop): look again.
      if (m.type == 'dues_reminder' || m.type == 'payment_received') {
        ref.invalidate(duesProvider);
        ref.invalidate(ordersListProvider(Scope.past));
      }
      // An order status the app draws itself: keep the one in the shade current too, not just the banner.
      final drawn = OrderProgress.fromPushData(m.data);
      if (drawn != null) unawaited(progress.show(drawn));
      ref.read(inAppPushProvider.notifier).show(m);
    }),
    source.opened.listen((m) => ref.read(pushTapProvider.notifier).open(_openedRoute(ref, m))),
    // Taps on an order's progress notification, which the app drew rather than Firebase.
    progress.tapped.map(_progressTap).listen(
          (m) => ref.read(pushTapProvider.notifier).open(_openedRoute(ref, m)),
        ),
  ];
  ref.onDispose(() {
    for (final s in subs) {
      s.cancel();
    }
  });

  // The app was started by tapping a notification: one from Firebase, else an order's progress the app drew.
  unawaited(
    ref.read(launchPushProvider.future).then((m) async {
      final id = m == null ? await progress.launchedBy() : null;
      final opened = m ?? (id == null ? null : _progressTap(id));
      if (opened != null && ref.mounted) ref.read(pushTapProvider.notifier).open(_openedRoute(ref, opened));
    }, onError: (_) {}),
  );
});

/// A tapped progress notification as a push: an in-app path is its link, anything else the order's id.
PushMessage _progressTap(String target) => PushMessage(data: target.startsWith('/') ? {'link': target} : {'orderId': target});

const _askedKey = 'push.asked.v1';

final pushOfferProvider = Provider<PushOffer>(PushOffer.new);

/// Offering notifications at the right moment (after the first booking), at most once.
class PushOffer {
  PushOffer(this._ref);
  final Ref _ref;

  /// Whether it is time to offer them: the system prompt can still be shown and the customer has not
  /// already said "Not now" to ours.
  Future<bool> shouldOffer() async {
    if (_ref.read(sharedPreferencesProvider).getBool(_askedKey) ?? false) return false;
    try {
      return await _ref.read(pushSourceProvider).permission() == PushPermission.notDetermined;
    } catch (_) {
      return false; // no push on this device (simulator, no Play services)
    }
  }

  /// Never offer again.
  Future<void> markOffered() => _ref.read(sharedPreferencesProvider).setBool(_askedKey, true);

  /// "Turn on notifications": the system prompt and, if allowed, registering this phone with the API.
  Future<PushPermission> turnOn() async {
    await markOffered();
    final result = await _ref.read(pushSourceProvider).request();
    if (result == PushPermission.granted) unawaited(_ref.read(deviceRegistrarProvider).register());
    return result;
  }
}
