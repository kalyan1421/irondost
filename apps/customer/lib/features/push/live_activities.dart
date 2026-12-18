import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/order_status.dart';
import '../../core/slots.dart';
import '../../data/api_client.dart';
import '../../l10n/l10n.dart';
import '../orders/orders_list.dart';
import 'device_registrar.dart';
import 'live_progress.dart';

/// iOS Live Activities for orders (lock screen and Dynamic Island), through the `irondost/live_activity` channel in
/// ios/Runner/LiveActivityChannel.swift.
abstract class LiveActivities {
  /// Starts or updates one activity per order in [orders] and ends every other one.
  Future<void> sync(List<OrderProgress> orders);

  /// `(orderId, token)` each time iOS gives an activity a push token.
  Stream<(String, String)> get tokens;
}

final liveActivitiesProvider = Provider<LiveActivities>((ref) => IosLiveActivities.instance);

class IosLiveActivities implements LiveActivities {
  IosLiveActivities._() {
    if (_supported) _channel.setMethodCallHandler(_fromNative);
  }

  static final instance = IosLiveActivities._();

  static const _channel = MethodChannel('irondost/live_activity');
  final _tokens = StreamController<(String, String)>.broadcast();

  bool get _supported => !kIsWeb && Platform.isIOS;

  Future<void> _fromNative(MethodCall call) async {
    if (call.method != 'token') return;
    final args = Map<String, Object?>.from(call.arguments as Map);
    final orderId = args['orderId'];
    final token = args['token'];
    if (orderId is String && token is String) _tokens.add((orderId, token));
  }

  @override
  Future<void> sync(List<OrderProgress> orders) async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('sync', {
        'orders': [
          for (final o in orders)
            {'orderId': o.orderId, 'orderNumber': o.orderNumber, 'title': o.title, 'body': o.body, 'step': o.step ?? 0, 'steps': o.steps},
        ],
      });
    } on MissingPluginException {
      // An older native build without the channel.
    } catch (e) {
      debugPrint('Live Activities not updated: $e');
    }
  }

  @override
  Stream<(String, String)> get tokens => _tokens.stream;
}

/// The lock-screen progress for one active order, in the app's own words (the server's pushes then keep it current).
OrderProgress progressOf(OrderDto o) => OrderProgress(
      orderId: o.id,
      orderNumber: o.orderNumber,
      status: o.status.toJson(),
      title: o.status.customerLabel,
      body: _nextWindow(o),
      step: o.status.timelineStep,
    );

/// "Pickup · Sat 19 Dec, 7–11 AM" before pickup, then the delivery window, as the Home card says it.
String _nextWindow(OrderDto o) {
  final beforePickup = o.status == OrderStatus.pending || o.status == OrderStatus.pickupAssigned;
  final when = '${dayLong(beforePickup ? o.pickupDate : o.deliveryDate)}, '
      '${windowFromLabel(beforePickup ? o.pickupSlotLabel : o.deliverySlotLabel)}';
  return keepWindowTogether(beforePickup ? appStrings.homeScreenPickupWhen(when) : appStrings.homeScreenDeliveryWhen(when));
}

/// Keeps the lock screen in step with the active orders: on iOS a Live Activity per order (its push token goes to the
/// API so status changes reach it while the app is closed), on Android the progress notifications of orders that
/// have ended come down. Watch it from the signed-in shell.
final liveOrderSyncProvider = Provider<void>((ref) {
  final activities = ref.watch(liveActivitiesProvider);
  final display = ref.watch(orderProgressDisplayProvider);
  // Tokens not yet accepted by the API: retried on the next sync (the phone may not have been registered yet).
  final pending = <String, String>{};

  Future<void> sendTokens() async {
    if (pending.isEmpty) return;
    final fcmToken = ref.read(deviceRegistrarProvider).token;
    if (fcmToken == null) return;
    for (final MapEntry<String, String>(key: orderId, value: token) in [...pending.entries]) {
      try {
        await ref.read(apiProvider).orders.liveActivitiesControllerRegister(
              id: orderId,
              body: LiveActivityTokenDto(fcmToken: fcmToken, activityToken: token),
            );
        pending.remove(orderId);
      } catch (e) {
        debugPrint('Live Activity token not sent for $orderId: $e');
      }
    }
  }

  final sub = activities.tokens.listen((t) {
    pending[t.$1] = t.$2;
    unawaited(sendTokens());
  });
  // A token that came before the phone was registered (the API answered 404) goes as soon as it is.
  final registered = ref.read(deviceRegistrarProvider).registered.listen((_) => unawaited(sendTokens()));
  ref.onDispose(() {
    sub.cancel();
    registered.cancel();
  });

  ref.listen(ordersListProvider(Scope.active), (_, next) {
    final list = next.value;
    if (list == null) return;
    // An order waiting for its online payment is not placed yet.
    final live = [for (final o in list.items) if (!o.awaitingPayment) progressOf(o)];
    pending.removeWhere((id, _) => !live.any((p) => p.orderId == id));
    unawaited(activities.sync(live));
    unawaited(display.clearExcept({for (final p in live) p.orderId}));
    unawaited(sendTokens());
  }, fireImmediately: true);
});
