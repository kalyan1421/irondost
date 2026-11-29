import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../l10n/l10n.dart';

/// Android shows a push on the channel the server names (`order_updates`), and only if the channel
/// exists. Creating them at start also lets customers tune order updates and offers separately in Settings.
/// The names and descriptions show in Android's settings, in [strings] (the app's current words by default).
/// Creating a channel again with new words renames it, so this can be called again after a language change.
Future<void> createNotificationChannels([AppLocalizations? strings]) async {
  if (!Platform.isAndroid) return;
  final s = strings ?? appStrings;
  try {
    final android = FlutterLocalNotificationsPlugin().resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(
      AndroidNotificationChannel(
        'order_updates',
        s.notificationChannelsOrderUpdates,
        description: s.notificationChannelsOrderUpdatesDescription,
        importance: Importance.high,
      ),
    );
    await android?.createNotificationChannel(
      AndroidNotificationChannel(
        'offers',
        s.notificationChannelsOffers,
        description: s.notificationChannelsOffersDescription,
      ),
    );
  } catch (e) {
    debugPrint('Notification channels not created: $e');
  }
}
