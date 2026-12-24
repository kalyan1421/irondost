// Shared set-up for the on-device flows in app_test.dart.
//
// These run the real app (real router, real providers, real HTTP) against a local API started with
// AUTH_DEV_BYPASS=true. See "On-device tests" in apps/customer/README.md.
import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:irondost_customer/app/app.dart';
import 'package:irondost_customer/app/env.dart';
import 'package:irondost_customer/app/provider_retry.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/addresses/location_service.dart';
import 'package:irondost_customer/features/addresses/place.dart';
import 'package:irondost_customer/features/auth/auth_repository.dart';
import 'package:irondost_customer/features/basket/basket.dart';
import 'package:irondost_customer/features/realtime/realtime.dart';
import 'package:irondost_customer/firebase_options.dart';
import 'package:irondost_customer/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// English copy from app_en.arb, so the flows don't hard-code what the screens say.
final en = lookupAppLocalizations(const Locale('en'));

/// Telugu copy from app_te.arb.
final te = lookupAppLocalizations(const Locale('te'));

/// The LB Nagar hub the local API's service area is centred on.
const hubLatitude = 17.346688;
const hubLongitude = 78.550438;

/// Starts the app the way `lib/main.dart` does, minus what can only happen once per process (`main()` assigns a
/// `late final` lifecycle listener, so it cannot be called a second time).
///
/// The one provider replaced is the phone's location: the system "Allow location?" prompt is native UI that Flutter
/// tests cannot tap, and a simulator has no real position. [HubLocation] answers as if the phone stood at the hub;
/// the service-area check, the map and everything after it are real.
Future<void> bootApp(WidgetTester tester) async {
  expect(AppEnv.devAuth, isTrue, reason: 'Run with --dart-define-from-file holding AUTH_MODE=dev (see README).');
  expect(
    Uri.parse(AppEnv.apiBaseUrl).host,
    anyOf('localhost', '127.0.0.1', '10.0.2.2'),
    reason: 'These flows create customers and orders: point API_BASE_URL at a local API only.',
  );
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  }
  await initializeDateFormatting('en_IN');
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      // A new key per flow: a fresh container, as on a cold start.
      key: UniqueKey(),
      retry: noAutomaticRetry,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        locationServiceProvider.overrideWithValue(HubLocation()),
        // WORKAROUND, remove when the API is fixed (see G6 notes, "Bug found"): the app sends `"phone": null` with
        // the name, and the API's PATCH /v1/me answers 500 to that, so no new customer gets past the name step.
        if (dropNullPhoneWorkaround)
          apiProvider.overrideWith((ref) {
            final dio = ref.watch(dioProvider);
            dio.interceptors.insert(0, const _DropNullPhone());
            return IronDostApi(dio);
          }),
        // The app's own socket, except that the token is read through the repository taken once, not through `ref`:
        // the app's version reads `ref` when a socket finishes connecting, which throws when that happens after the
        // flow ended and its ProviderScope was disposed (see G6 notes). Same socket, same token.
        realtimeSourceProvider.overrideWith((ref) {
          final auth = ref.read(authRepositoryProvider);
          return SocketRealtimeSource(baseUrl: AppEnv.apiBaseUrl, token: auth.token);
        }),
      ],
      child: const IronDostApp(),
    ),
  );
}

/// Starts from a fresh install: no one signed in, no saved language or other settings. The keychain outlives an
/// uninstall on iOS, so a device that ran the app before would otherwise still be signed in, in its last language.
Future<void> resetAppData() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.clear();
  await const FlutterSecureStorage().deleteAll();
}

/// Off by default since the API fix (#26, 2 Dec 2026): flow 1 now sends the real `"phone": null` and guards against the
/// 500 coming back. Set `G6_NULL_PHONE_WORKAROUND=true` only to test against an API older than #26.
const dropNullPhoneWorkaround = bool.fromEnvironment('G6_NULL_PHONE_WORKAROUND', defaultValue: false);

/// Leaves a null `phone` out of PATCH /v1/me, which is what the API's `@IsOptional() phone?: string` expects.
class _DropNullPhone extends Interceptor {
  const _DropNullPhone();

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final body = options.data;
    if (options.method == 'PATCH' && options.path == '/v1/me' && body is Map<String, dynamic> && body['phone'] == null) {
      options.data = Map<String, dynamic>.of(body)..remove('phone');
    }
    handler.next(options);
  }
}

/// Pumps frames until [finder] matches, or fails after [timeout] saying what it was waiting for.
/// Used instead of `pumpAndSettle`, which never returns while the map or a spinner animates.
Future<void> pumpUntil(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 20),
  String? reason,
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  fail(
    'Timed out after ${timeout.inSeconds}s waiting for ${reason ?? finder.describeMatch(Plurality.one)}: $finder\n'
    'On screen: ${visibleTexts().join(' | ')}',
  );
}

/// The text on screen, for failure messages: what the app showed instead of what a flow expected.
List<String> visibleTexts() => find
    .byType(Text)
    .evaluate()
    .map((e) => (e.widget as Text).data ?? (e.widget as Text).textSpan?.toPlainText() ?? '')
    .where((t) => t.isNotEmpty)
    .take(40)
    .toList();

/// Waits until [finder] matches nothing (a spinner gone, a screen left).
Future<void> pumpUntilGone(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 20),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isEmpty) return;
  }
  fail('Timed out after ${timeout.inSeconds}s waiting for this to go away: $finder');
}

/// Lets a navigation or a sheet animation finish without waiting for everything to settle.
Future<void> pumpFor(WidgetTester tester, [Duration duration = const Duration(milliseconds: 600)]) async {
  final end = DateTime.now().add(duration);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Waits for [finder], scrolls it into view and taps it.
Future<void> tapWhenShown(WidgetTester tester, Finder finder, {Duration timeout = const Duration(seconds: 20)}) async {
  await pumpUntil(tester, finder, timeout: timeout);
  await tester.ensureVisible(finder.first);
  await tester.pump();
  await tester.tap(finder.first, warnIfMissed: false);
  await tester.pump();
}

/// A Text showing [text], ignoring the no-break spaces the app puts between last words (`keepLastWordsTogether`).
Finder textIgnoringNoBreak(String text) => find.byWidgetPredicate(
      (w) => w is Text && (w.data ?? w.textSpan?.toPlainText())?.replaceAll('\u00A0', ' ').replaceAll('\u2060', '') == text,
      description: 'text "$text"',
    );

/// Scrolls the screen's main list down until [finder] is built (lists build lazily), then taps it.
Future<void> scrollToAndTap(WidgetTester tester, Finder finder) async {
  await pumpUntil(tester, find.byType(Scrollable), reason: 'a scrolling list');
  await tester.scrollUntilVisible(finder, 300, scrollable: find.byType(Scrollable).first, maxScrolls: 30);
  await tapWhenShown(tester, finder);
}

/// Taps the app bar's back arrow (`tester.pageBack` looks for the Cupertino one on iOS; the app uses Material's).
Future<void> goBack(WidgetTester tester) async {
  await tapWhenShown(tester, find.byType(BackButtonIcon));
  await pumpFor(tester);
}

/// The text field under an `IdTextField` [label]: the TextField whose nearest Column starts with that label.
Finder fieldLabelled(String label) => find.byElementPredicate((element) {
      if (element.widget is! TextField) return false;
      Widget? column;
      element.visitAncestorElements((ancestor) {
        if (ancestor.widget is Column) {
          column = ancestor.widget;
          return false;
        }
        return true;
      });
      final children = (column as Column?)?.children ?? const <Widget>[];
      return children.isNotEmpty && children.first is Text && (children.first as Text).data == label;
    }, description: 'the "$label" field');

/// Types [text] into the field labelled [label] and closes the keyboard.
Future<void> fillField(WidgetTester tester, String label, String text) async {
  final field = fieldLabelled(label);
  await pumpUntil(tester, find.byType(Scrollable), reason: 'a form');
  // The keyboard from the previous field shrinks the list while it slides in, and lists build lazily: a field below
  // the fold stops existing. Close it first, then scroll the field into view.
  await hideKeyboard(tester);
  await tester.scrollUntilVisible(field, 200, scrollable: find.byType(Scrollable).first, maxScrolls: 30);
  await tester.pump();
  await tester.enterText(field, text);
  await tester.pump();
}

/// Closes the on-screen keyboard so the buttons under it are hit-testable.
Future<void> hideKeyboard(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
  await pumpFor(tester, const Duration(milliseconds: 400));
}

/// A new 10-digit number for this run, so runs never collide: 90000 + the last 5 digits of the clock.
String newTestPhone() {
  final ms = DateTime.now().millisecondsSinceEpoch.toString();
  return '90000${ms.substring(ms.length - 5)}';
}

/// The phone's location, as if it stood at the IronDost hub in LB Nagar. The geocoder's answer leaves out the PIN
/// code, so the address form asks for it, as it does on a real phone when the geocoder can't tell.
class HubLocation implements LocationService {
  Place _at(double latitude, double longitude) => Place(
        latitude: latitude,
        longitude: longitude,
        street: 'LB Nagar Main Road',
        area: 'LB Nagar',
        city: 'Hyderabad',
        state: 'Telangana',
      );

  @override
  Future<LocationAccess> requestAccess() async => LocationAccess.granted;

  /// As slow as a quick GPS fix. Answering at once would beat the map's creation, so the map would not move to the
  /// hub and its first camera rest (on Hyderabad's centre, outside the area) would replace the place.
  @override
  Future<Place?> currentPlace({bool quiet = false}) async {
    await Future<void>.delayed(const Duration(seconds: 3));
    return _at(hubLatitude, hubLongitude);
  }

  @override
  Future<Place?> reverse(double latitude, double longitude) async => _at(latitude, longitude);

  @override
  Future<List<Place>> search(String query) async => [_at(hubLatitude, hubLongitude)];

  @override
  Future<void> openSettings(LocationAccess access) async {}
}
