import 'dart:async';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart' show PlatformDispatcher, kDebugMode;
import 'package:flutter/widgets.dart';

/// Debug builds report to Crashlytics only when `--dart-define=CRASHLYTICS_DEBUG=true` is passed.
const bool _crashlyticsInDebug = bool.fromEnvironment('CRASHLYTICS_DEBUG');

/// Breadcrumbs and user-id sink for crash reports.
///
/// Defaults to no-ops so unit and widget tests run silently without platform channels;
/// [setUpCrashReporting] wires Crashlytics (when Firebase is enabled) or [debugPrint].
abstract final class CrashLog {
  static void Function(String message) sink = _ignoreString;
  static void Function(String userId) userIdSink = _ignoreString;

  static void log(String message) => sink(message);

  /// Associates subsequent crash reports with [userId] (UUID only — never phone or email).
  /// Passing `null` or empty clears the identifier on sign-out.
  static void setUserId(String? userId) {
    final sanitized = (userId ?? '').trim();
    // Defence in depth: refuse any string that looks like an email or E.164 phone number.
    if (sanitized.contains('@') || sanitized.startsWith('+')) {
      return;
    }
    userIdSink(sanitized);
  }

  /// Resets sinks back to silent no-ops for tests.
  static void resetForTest() {
    sink = _ignoreString;
    userIdSink = _ignoreString;
  }

  static void _ignoreString(String _) {}
}

/// Wires [CrashLog], [FlutterError.onError], and [PlatformDispatcher.instance.onError].
Future<void> setUpCrashReporting({required bool firebaseEnabled}) async {
  if (!firebaseEnabled) {
    CrashLog.sink = (message) => debugPrint('[crash] $message');
    CrashLog.userIdSink = (_) {};
    final previous = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      if (previous != null) {
        previous(details);
      } else {
        FlutterError.presentError(details);
      }
      debugPrint('[crash] flutter_error ${details.exception.runtimeType}');
    };
    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      debugPrint('[crash] uncaught_error ${error.runtimeType}');
      if (kDebugMode) {
        debugPrint('$stack');
      }
      return true;
    };
    return;
  }

  final crashlytics = FirebaseCrashlytics.instance;
  final collect = !kDebugMode || _crashlyticsInDebug;
  await crashlytics.setCrashlyticsCollectionEnabled(collect);
  if (!collect) {
    CrashLog.sink = (message) => debugPrint('[crash] $message');
    CrashLog.userIdSink = (_) {};
    return;
  }

  CrashLog.sink = (message) => unawaited(crashlytics.log(message));
  CrashLog.userIdSink = (id) => unawaited(crashlytics.setUserIdentifier(id));

  final previous = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    previous?.call(details);
    unawaited(crashlytics.recordFlutterError(details));
  };
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    unawaited(crashlytics.recordError(error, stack, fatal: true));
    return true;
  };
}

/// Records which route becomes visible so crash reports show the active screen without route params or PII.
class CrashLogObserver extends NavigatorObserver {
  void _screen(Route<dynamic>? route) {
    final name = route?.settings.name;
    CrashLog.log('screen ${name == null || name.isEmpty ? '?' : name}');
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _screen(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _screen(newRoute);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _screen(previousRoute);
}
