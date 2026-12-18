import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show PlatformDispatcher, kDebugMode, kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/env.dart';
import 'app/provider_retry.dart';
import 'core/crash_log.dart';
import 'features/basket/basket.dart';
import 'features/push/live_progress.dart';
import 'features/push/notification_channels.dart';
import 'firebase_options.dart';

/// Held for the lifetime of the process so Crashlytics breadcrumbs show whether the app was backgrounded before an OS kill.
late final AppLifecycleListener lifecycleListener;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await _setUpCrashReporting();
  // Order progress pushes that arrive while the app is closed are drawn by the app itself (Android).
  FirebaseMessaging.onBackgroundMessage(onBackgroundPush);
  if (kReleaseMode) {
    final problem = AppEnv.releaseProblem;
    if (problem != null) {
      throw StateError('Release build with a development configuration: $problem. Build with --dart-define-from-file=env/prod.json.');
    }
  }
  final (_, prefs, _) = await (
    initializeDateFormatting('en_IN'),
    SharedPreferences.getInstance(),
    createNotificationChannels(),
  ).wait;
  runApp(
    ProviderScope(
      retry: noAutomaticRetry,
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const IronDostApp(),
    ),
  );
  lifecycleListener = AppLifecycleListener(
    onStateChange: (state) => CrashLog.log('lifecycle ${state.name}'),
  );
}

/// Debug builds report crashes only with `--dart-define=CRASHLYTICS_DEBUG=true` (to force a test crash for the
/// Firebase console). No user identifier is ever set, so crash data stays "not linked" to a person.
const _crashlyticsInDebug = bool.fromEnvironment('CRASHLYTICS_DEBUG');

Future<void> _setUpCrashReporting() async {
  final crashlytics = FirebaseCrashlytics.instance;
  final enabled = !kDebugMode || _crashlyticsInDebug;
  await crashlytics.setCrashlyticsCollectionEnabled(enabled);
  if (!enabled) return;
  CrashLog.sink = crashlytics.log;
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    previous?.call(details);
    unawaited(crashlytics.recordFlutterError(details));
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    unawaited(crashlytics.recordError(error, stack));
    return true;
  };
}
