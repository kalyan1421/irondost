import 'dart:async';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/routes.dart';
import '../../l10n/l10n.dart';

/// Where an order is, as the lock screen shows it: the server's words for the latest status and the step on the
/// app's 5-step timeline (Booked, Picked up, Cleaning, Out for delivery, Delivered).
@immutable
class OrderProgress {
  const OrderProgress({
    required this.orderId,
    this.orderNumber = '',
    required this.status,
    required this.title,
    required this.body,
    this.step,
    this.steps = 5,
    this.link,
  });

  final String orderId;

  /// Where a tap goes when the push says (`/orders/<id>?rate=1` once delivered); null opens the order.
  final String? link;
  final String orderNumber;

  /// The API's status name, e.g. `OUT_FOR_DELIVERY`.
  final String status;
  final String title;
  final String body;
  final int? step;
  final int steps;

  /// Delivered or cancelled: no more updates, so the notification can be swiped away.
  bool get isFinal => status == 'DELIVERED' || status == 'CANCELLED';

  /// The progress in an order-status push that the app is meant to draw itself (one with no notification of its own,
  /// carrying `title`). Null for anything else.
  static OrderProgress? fromPushData(Map<String, String> data) {
    final orderId = data['orderId'];
    final status = data['status'];
    final title = data['title'];
    if (data['type'] != 'order_status' || !Routes.isEntityId(orderId) || status == null || title == null) return null;
    return OrderProgress(
      orderId: orderId!,
      orderNumber: data['orderNumber'] ?? '',
      status: status,
      title: title,
      body: data['body'] ?? '',
      step: int.tryParse(data['step'] ?? ''),
      steps: int.tryParse(data['steps'] ?? '') ?? 5,
      link: (data['link'] ?? '').startsWith('/') ? data['link'] : null,
    );
  }
}

/// A stable notification id for an order, the same in every isolate and every run (String.hashCode is not).
@visibleForTesting
int notificationIdFor(String orderId) {
  var h = 0x811c9dc5;
  for (final unit in orderId.codeUnits) {
    h = ((h ^ unit) * 0x01000193) & 0x7fffffff;
  }
  return h;
}

/// Draws an order's progress as one notification per order. Android only; elsewhere it does nothing.
abstract class OrderProgressDisplay {
  Future<void> show(OrderProgress p);

  /// Takes down the progress of orders that are no longer active (an end push that never arrived).
  Future<void> clearExcept(Set<String> activeOrderIds);

  /// What the customer tapped on an order's progress notification, while the app was running: the order id, or the
  /// in-app path the push carried.
  Stream<String> get tapped;

  /// The order whose progress notification started the app, if one did.
  Future<String?> launchedBy();
}

final orderProgressDisplayProvider = Provider<OrderProgressDisplay>((ref) => AndroidOrderProgress.instance);

/// The Android implementation: an ongoing notification on the order-updates channel, with a progress bar, that the
/// next status replaces (same id and tag) until delivery or cancellation.
class AndroidOrderProgress implements OrderProgressDisplay {
  AndroidOrderProgress._();

  static final instance = AndroidOrderProgress._();

  final _plugin = FlutterLocalNotificationsPlugin();
  final _taps = StreamController<String>.broadcast();
  Future<bool>? _ready;

  bool get _supported => !kIsWeb && Platform.isAndroid;

  /// Sets the plugin up once per isolate. Never asks for permission (Firebase does that, from the notifications screen).
  Future<bool> _init() => _ready ??= () async {
        try {
          await _plugin.initialize(
            settings: const InitializationSettings(android: AndroidInitializationSettings('ic_stat_irondost')),
            onDidReceiveNotificationResponse: (r) {
              if (_tapTarget(r.payload) case final t?) _taps.add(t);
            },
          );
          return true;
        } catch (e) {
          debugPrint('Order progress notifications unavailable: $e');
          return false;
        }
      }();

  @override
  Future<void> show(OrderProgress p) async {
    if (!_supported || !await _init()) return;
    final step = p.step;
    final drawBar = !p.isFinal && step != null && step > 0;
    await _plugin.show(
      id: notificationIdFor(p.orderId),
      title: p.title,
      body: p.body,
      // The tap target: the push's link (the rating card after delivery), else the order.
      payload: p.link ?? p.orderId,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'order_updates',
          appStrings.notificationChannelsOrderUpdates,
          channelDescription: appStrings.notificationChannelsOrderUpdatesDescription,
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_stat_irondost',
          tag: p.orderId,
          category: AndroidNotificationCategory.status,
          // Stays in the shade while the order is moving; the last one can be swiped away.
          ongoing: !p.isFinal,
          autoCancel: p.isFinal,
          // If the last push never arrives (the phone was off, a battery saver held it), it still goes in two days.
          timeoutAfter: p.isFinal ? null : const Duration(hours: 48).inMilliseconds,
          showProgress: drawBar,
          maxProgress: p.steps,
          progress: drawBar ? step : 0,
          styleInformation: BigTextStyleInformation(p.body),
        ),
      ),
    );
  }

  @override
  Future<void> clearExcept(Set<String> activeOrderIds) async {
    if (!_supported || !await _init()) return;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      for (final n in await android?.getActiveNotifications() ?? const <ActiveNotification>[]) {
        final tag = n.tag;
        // Only the ones this class drew: its id for the order, and an order that has ended.
        if (tag == null || activeOrderIds.contains(tag) || n.id != notificationIdFor(tag)) continue;
        if (n.payload == null) continue;
        await _plugin.cancel(id: n.id!, tag: tag);
      }
    } catch (e) {
      debugPrint('Could not tidy order progress notifications: $e');
    }
  }

  @override
  Stream<String> get tapped => _taps.stream;

  @override
  Future<String?> launchedBy() async {
    if (!_supported || !await _init()) return null;
    final details = await _plugin.getNotificationAppLaunchDetails();
    return details?.didNotificationLaunchApp == true ? _tapTarget(details?.notificationResponse?.payload) : null;
  }

  /// An order id or an in-app path, as [show] stores it; anything else is ignored.
  static String? _tapTarget(String? payload) =>
      payload != null && (Routes.isEntityId(payload) || payload.startsWith('/')) ? payload : null;
}

/// Firebase calls this in a background isolate for a push that arrives while the app is not on screen. Status pushes
/// that the app draws itself carry no notification of their own, so this is the only place they get shown.
@pragma('vm:entry-point') // l10n-ignore: compiler annotation
Future<void> onBackgroundPush(RemoteMessage message) async {
  if (kIsWeb || !Platform.isAndroid || message.notification != null) return;
  final progress = OrderProgress.fromPushData({for (final e in message.data.entries) e.key: '${e.value}'});
  if (progress != null) await AndroidOrderProgress.instance.show(progress);
}
