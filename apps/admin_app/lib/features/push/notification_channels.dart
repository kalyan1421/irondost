import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../l10n/l10n.dart';

/// Channel ID used by the IronDost API (`PushService`) for non-offer order and issue pushes.
const String adminOrdersChannelId = 'order_updates';

const MethodChannel _notificationsChannel = MethodChannel(
  'com.irondost.admin/notifications',
);

/// Creates the Android `"Orders"` notification channel (`order_updates`) so FCM alerts display with high importance.
Future<void> createNotificationChannels([AppLocalizations? l10n]) async {
  if (kIsWeb || !Platform.isAndroid) return;
  final strings = l10n ?? lookupAppLocalizations(englishLocale);
  try {
    await _notificationsChannel.invokeMethod<void>(
      'createChannel',
      <String, String>{
        'id': adminOrdersChannelId,
        'name': strings.notificationChannelOrdersName,
        'description': strings.notificationChannelOrdersDescription,
      },
    );
  } on MissingPluginException {
    // Running inside unit/widget tests without the native runner activity.
  } on Object catch (error) {
    debugPrint('Notification channel setup skipped: ${error.runtimeType}');
  }
}
