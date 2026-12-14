// Shared helpers for the on-device flows in `integration_test/app_test.dart`.
//
// Runs the real IronDost Admin app (real router, real providers, real HTTP)
// against a local API started with `AUTH_DEV_BYPASS=true` on port 4010.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:irondost_admin/app/app.dart';
import 'package:irondost_admin/app/env.dart';
import 'package:irondost_admin/core/phone.dart';
import 'package:irondost_admin/data/api_client.dart';
import 'package:irondost_admin/features/auth/auth_repository.dart';
import 'package:irondost_admin/features/photos/photo_picker.dart';
import 'package:irondost_admin/features/realtime/realtime.dart';
import 'package:irondost_admin/l10n/l10n.dart';
import 'package:irondost_admin/main.dart';

/// English strings from `app_en.arb`, so assertions follow localized copy.
final AppLocalizations en = lookupAppLocalizations(const Locale('en'));

/// Dedicated local test customer phone searched in Flow 2.
const String integrationCustomerPhone = '+919000193939';

/// Resolved local fixture identifiers prepared against the local API before UI
/// flows start.
class LocalAdminFixture {
  const LocalAdminFixture({
    required this.adminPhone,
    required this.customerId,
    required this.customerPhone,
    required this.item1Id,
    required this.item1Quantity,
    required this.item2Id,
  });

  final String adminPhone;
  final String customerId;
  final String customerPhone;
  final String item1Id;
  final int item1Quantity;
  final String item2Id;
}

/// Validates that the test was started in `dev` flavor against a local API.
String verifiedDevAdminPhone() {
  expect(
    AppEnv.isDev,
    isTrue,
    reason: 'Run with --dart-define=FLAVOR=dev (see README.md).',
  );
  expect(
    Uri.parse(AppEnv.apiBaseUrl).host,
    anyOf('localhost', '127.0.0.1', '10.0.2.2'),
    reason:
        'On-device integration tests create orders and must point API_BASE_URL '
        'at a local API only.',
  );
  final rawPhone = AppEnv.devAdminPhone.trim().isNotEmpty
      ? AppEnv.devAdminPhone.trim()
      : '+919000000000';
  final normalized = IndianPhone.normalize(rawPhone);
  expect(
    normalized,
    isNotNull,
    reason: 'DEV_ADMIN_PHONE ($rawPhone) must be a valid +91 mobile number.',
  );
  return normalized!;
}

/// Ensures the local API has an active customer with a primary serviceable
/// Hyderabad address and at least two active catalogue items.
Future<LocalAdminFixture> prepareLocalFixture() async {
  final adminPhone = verifiedDevAdminPhone();
  final dio = Dio(
    BaseOptions(
      baseUrl: AppEnv.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      headers: <String, String>{
        Headers.acceptHeader: Headers.jsonContentType,
        'Authorization': 'Bearer dev:$adminPhone',
      },
    ),
  );

  try {
    // Ensure the admin dev session is linked to its user record first.
    await dio.post<Object?>(
      '/v1/auth/session',
      data: const <String, Object?>{'app': 'ADMIN'},
    );

    final api = IronDostAdminApi(dio);
    final settings = await api.openapi.adminControllerGetSettings();
    final pincodes = settings.servicePincodes;
    final pincode = pincodes.isNotEmpty ? pincodes.first : '500034';
    final lat = settings.serviceCenterLatitude?.toDouble() ?? 17.4126;
    final lng = settings.serviceCenterLongitude?.toDouble() ?? 78.4482;

    final found = await api.openapi.adminControllerCustomers(
      search: integrationCustomerPhone,
      page: 1,
      pageSize: 10,
    );
    String? customerId;
    for (final c in found.items) {
      if (c.phone == integrationCustomerPhone && c.isActive) {
        customerId = c.id;
        break;
      }
    }
    if (customerId == null) {
      final created = await api.openapi.adminControllerCreateCustomer(
        body: const CreateCustomerDto(
          phone: integrationCustomerPhone,
          name: 'Kavitha Reddy',
        ),
      );
      customerId = created.id;
    }

    final addresses = await api.openapi.adminControllerAddressesOf(
      id: customerId,
    );
    final hasServiceablePrimary = addresses.any(
      (a) => a.isPrimary && a.serviceable,
    );
    if (!hasServiceablePrimary) {
      await api.openapi.adminControllerAddAddress(
        id: customerId,
        body: CreateAddressDto(
          label: 'Home',
          houseNo: 'Flat 302',
          building: 'Palm Residency',
          street: 'Road No. 12',
          area: 'Banjara Hills',
          city: 'Hyderabad',
          state: 'Telangana',
          pincode: pincode,
          latitude: lat,
          longitude: lng,
          isPrimary: true,
        ),
      );
    }

    final categories = await api.openapi.adminCatalogControllerList();
    final activeItems = <CatalogItemDto>[
      for (final category in categories)
        if (category.isActive)
          for (final item in category.items)
            if (item.isActive) item,
    ];
    expect(
      activeItems.length,
      greaterThanOrEqualTo(2),
      reason:
          'Local API must have at least 2 active catalogue items (run prisma '
          'db seed on apps/api).',
    );

    final config = await api.openapi.publicConfigControllerGet();
    final item1 = activeItems[0];
    final item2 = activeItems[1];
    final unit1 = item1.effectivePricePaise.toInt();
    final neededAfterSecond =
        config.minOrderPaise.toInt() - item2.effectivePricePaise.toInt();
    final item1Qty = neededAfterSecond <= 0 || unit1 <= 0
        ? 1
        : ((neededAfterSecond + unit1 - 1) ~/ unit1).clamp(1, 25);

    return LocalAdminFixture(
      adminPhone: adminPhone,
      customerId: customerId,
      customerPhone: integrationCustomerPhone,
      item1Id: item1.id,
      item1Quantity: item1Qty,
      item2Id: item2.id,
    );
  } finally {
    dio.close();
  }
}

/// Reads the 4-digit delivery handover code visible to the customer so Flow 3
/// can type it on the staff Delivery screen just as a customer gives it at the
/// door.
Future<String?> fetchCustomerDeliveryCode({
  required String orderId,
  required String customerPhone,
}) async {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppEnv.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: <String, String>{
        Headers.acceptHeader: Headers.jsonContentType,
        'Authorization': 'Bearer dev:$customerPhone',
      },
    ),
  );
  try {
    await dio.post<Object?>(
      '/v1/auth/session',
      data: const <String, Object?>{'app': 'CUSTOMER'},
    );
    final response = await dio.get<Object?>('/v1/orders/$orderId');
    final data = response.data;
    final code = data is Map<String, Object?> ? data['deliveryCode'] : null;
    return code is String && code.trim().length == 4 ? code.trim() : null;
  } on Object {
    return null;
  } finally {
    dio.close();
  }
}

/// Clears saved secure-storage tokens so Flow 1 boots signed out.
Future<void> resetAdminAppData() async {
  await const FlutterSecureStorage().deleteAll();
}

/// Deterministic [PhotoPicker] backed by a bundled brand PNG so pickup photo
/// uploads run end-to-end against `/v1/admin/uploads/intake-photos` without
/// invoking the native iOS/Android camera picker UI.
class BundledAssetPhotoPicker implements PhotoPicker {
  const BundledAssetPhotoPicker();

  @override
  Future<List<PickedPhoto>> pick({
    required PhotoPickSource source,
    required int limit,
  }) async {
    if (limit < 1) return const <PickedPhoto>[];
    final data = await rootBundle.load('assets/brand/irondost-mark.png');
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    return <PickedPhoto>[PickedPhoto(name: 'pickup-intake.png', bytes: bytes)];
  }
}

/// Boots the real [IronDostAdminApp] in a fresh [ProviderScope].
///
/// Only [photoPickerProvider] (native camera UI cannot be tapped by Flutter
/// tests) and [realtimeSourceProvider] (captures `auth.token` without reading a
/// disposed `ref` if a socket connects as a test ends) are overridden.
Future<void> bootAdminApp(WidgetTester tester) async {
  verifiedDevAdminPhone();
  await initializeDateFormatting('en_IN');
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: noAutomaticRetry,
      overrides: [
        photoPickerProvider.overrideWithValue(const BundledAssetPhotoPicker()),
        realtimeSourceProvider.overrideWith((ref) {
          final auth = ref.read(authRepositoryProvider);
          return SocketRealtimeSource(
            baseUrl: AppEnv.apiBaseUrl,
            token: auth.token,
          );
        }),
      ],
      child: const IronDostAdminApp(),
    ),
  );
}

/// Pumps frames until [finder] matches, or fails after [timeout] with visible
/// screen text for diagnostics. Avoids `pumpAndSettle`, which hangs while a
/// spinner or live socket timer is active.
Future<void> pumpUntil(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 25),
  String? reason,
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  fail(
    'Timed out after ${timeout.inSeconds}s waiting for '
    '${reason ?? finder.toString()}.\n'
    'Visible text: ${visibleTexts().join(' | ')}',
  );
}

/// Pumps frames until [predicate] returns `true`.
Future<void> pumpUntilCondition(
  WidgetTester tester,
  bool Function() predicate, {
  Duration timeout = const Duration(seconds: 25),
  required String reason,
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (predicate()) return;
  }
  fail(
    'Timed out after ${timeout.inSeconds}s waiting for $reason.\n'
    'Visible text: ${visibleTexts().join(' | ')}',
  );
}

/// Pumps for a fixed duration in 100 ms steps (useful for search debounces).
Future<void> pumpFor(
  WidgetTester tester, [
  Duration duration = const Duration(milliseconds: 450),
]) async {
  final steps = (duration.inMilliseconds / 100).ceil();
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Waits for a widget with `ValueKey<String>(key)`, scrolls it into view if
/// needed, and taps it (never using raw screen coordinates).
Future<void> tapByKey(
  WidgetTester tester,
  String key, {
  Duration timeout = const Duration(seconds: 25),
  String? reason,
}) async {
  final finder = find.byKey(ValueKey<String>(key));
  await pumpUntil(tester, finder, timeout: timeout, reason: reason ?? key);
  await _clearMessageBars(tester, finder);
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 100));
}

/// Waits for a `FilledButton` with `ValueKey<String>(key)` to become enabled
/// (`onPressed != null`), scrolls it into view, and taps it.
Future<void> tapEnabledFilledButtonByKey(
  WidgetTester tester,
  String key, {
  Duration timeout = const Duration(seconds: 25),
  String? reason,
}) async {
  final finder = find.byKey(ValueKey<String>(key));
  await pumpUntilCondition(
    tester,
    () {
      if (finder.evaluate().isEmpty) return false;
      final button = tester.widget<FilledButton>(finder);
      return button.onPressed != null;
    },
    timeout: timeout,
    reason: reason ?? '$key enabled',
  );
  await _clearMessageBars(tester, finder);
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 100));
}

/// Enters [text] into the `TextField` / `TextFormField` identified by
/// `ValueKey<String>(key)` and dismisses the software keyboard.
Future<void> enterTextByKey(
  WidgetTester tester,
  String key,
  String text, {
  Duration timeout = const Duration(seconds: 25),
}) async {
  final finder = find.byKey(ValueKey<String>(key));
  await pumpUntil(tester, finder, timeout: timeout, reason: key);
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.enterText(finder, text);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump(const Duration(milliseconds: 100));
}

/// Waits until the Today tab has mounted and finished its initial board load.
Future<void> waitForTodayReady(WidgetTester tester) async {
  await pumpUntilCondition(
    tester,
    () {
      final attentionTile = find.byKey(
        const ValueKey<String>('today-attention-open-issues'),
      );
      final emptyToday = find.text(en.todayEmptyTitle);
      return attentionTile.evaluate().isNotEmpty ||
          emptyToday.evaluate().isNotEmpty;
    },
    timeout: const Duration(seconds: 30),
    reason: 'Today tab board or empty state',
  );
}

/// Collects visible [Text] strings on screen for failure diagnostics.
List<String> visibleTexts() => find
    .byType(Text)
    .evaluate()
    .map((e) => (e.widget as Text).data ?? '')
    .where((s) => s.trim().isNotEmpty)
    .toList();

/// A message bar from an earlier step can still cover a pinned button: the test only draws frames now
/// and then, so its timer has not run out. A person would wait it out; the test clears it.
Future<void> _clearMessageBars(WidgetTester tester, Finder target) async {
  if (find.byType(SnackBar).evaluate().isEmpty) return;
  ScaffoldMessenger.maybeOf(tester.element(target))?.clearSnackBars();
  await tester.pump(const Duration(milliseconds: 300));
}
