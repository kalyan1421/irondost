import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/app/provider_retry.dart';
import 'package:irondost_customer/app/redirect.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/startup/startup.dart';

void main() {
  const config = PublicConfigDto(
    appName: 'IronDost',
    supportPhone: '+917993434932',
    supportEmail: null,
    minOrderPaise: 0,
    deliveryFeePaise: 0,
    freeDeliveryAbovePaise: null,
    minTurnaroundHours: 20,
    maxAdvanceDays: 30,
    expressEnabled: false,
    expressTurnaroundHours: 24,
    expressSurchargePercent: 50,
    expressMinFeePaise: 3000,
    slots: [],
  );
  AppVersionDto version(String min, String latest) => AppVersionDto(
        app: ClientApp.customer,
        platform: DevicePlatform.android,
        minVersion: min,
        latestVersion: latest,
        storeUrl: null,
        message: null,
      );
  const ok = AsyncData(Startup(config: config, installedVersion: '2.0.0'));
  const complete = Profile(id: 'u1', phone: '+919876543210', name: 'Priya Sharma', isComplete: true);
  const incomplete = Profile(id: 'u1', phone: '+919876543210', isComplete: false);

  const home = AddressDto(
    id: 'a1',
    label: 'Home',
    houseNo: '302',
    building: 'Sai Residency',
    street: 'Road No. 12',
    area: 'Banjara Hills',
    landmark: null,
    city: 'Hyderabad',
    state: 'Telangana',
    pincode: '500034',
    latitude: 17.4126,
    longitude: 78.4482,
    isPrimary: true,
    formatted: '302, Sai Residency, Road No. 12, Banjara Hills, Hyderabad 500034',
    serviceable: true,
    notServiceableReason: null,
  );
  const withAddress = AsyncData<List<AddressDto>>([home]);

  String? go(
    String location, {
    AsyncValue<Startup> startup = ok,
    required AsyncValue<Session> session,
    AsyncValue<List<AddressDto>> addresses = withAddress,
    bool phoneAsked = false,
  }) =>
      redirectFor(startup: startup, session: session, addresses: addresses, phoneAsked: phoneAsked, location: location);

  test('policies stay public without weakening other route protection', () {
    for(final policy in Routes.publicLegalRoutes) {
      expect(go(policy, session: const AsyncData(SignedOut())), isNull);
      expect(go(policy, startup: const AsyncError(ApiFailure(ApiFailureKind.offline), StackTrace.empty), session: const AsyncLoading()), isNull);
    }
    expect(go(Routes.editProfile, session: const AsyncData(SignedOut())), Routes.welcome);
    expect(go('/legal/unknown', session: const AsyncData(SignedOut())), Routes.welcome);
  });

  test('shows the launch screen until startup and session are known', () {
    expect(go(Routes.home, startup: const AsyncLoading(), session: const AsyncLoading()), Routes.launch);
    expect(go(Routes.home, session: const AsyncLoading()), Routes.launch);
    expect(go(Routes.launch, session: const AsyncLoading()), isNull);
  });

  test('sends offline and server failures to the unavailable screen', () {
    expect(
      go(Routes.home, startup: const AsyncError(ApiFailure(ApiFailureKind.offline), StackTrace.empty), session: const AsyncLoading()),
      Routes.unavailable,
    );
    expect(go(Routes.home, session: const AsyncError(ApiFailure(ApiFailureKind.server), StackTrace.empty)), Routes.unavailable);
  });

  /// A startup provider state whose refresh failed while still holding [previous], as happens when checkout
  /// invalidates `startupProvider` during a transient drop.
  Future<AsyncValue<Startup>> failedStartupRefreshFrom(Startup previous) async {
    var first = true;
    final provider = FutureProvider<Startup>(
      (ref) => first ? Future.value(previous) : Future<Startup>.error(const ApiFailure(ApiFailureKind.offline)),
    );
    final container = ProviderContainer(retry: noAutomaticRetry);
    addTearDown(container.dispose);
    container.listen(provider, (_, _) {});
    await container.read(provider.future);
    first = false;
    container.invalidate(provider);
    try {
      await container.read(provider.future);
    } on ApiFailure {
      // Expected: leaves AsyncError carrying the previous Startup value.
    }
    return container.read(provider);
  }

  test('a failed startup refresh keeps using the earlier value instead of showing unavailable', () async {
    final refreshed = await failedStartupRefreshFrom(ok.value);
    expect(refreshed.hasError, isTrue);
    expect(refreshed.isLoading, isFalse);
    expect(refreshed.hasValue, isTrue);
    expect(go(Routes.checkout, startup: refreshed, session: const AsyncData(SignedIn(complete))), isNull);
    expect(go(Routes.home, startup: refreshed, session: const AsyncData(SignedIn(complete))), isNull);
    expect(go(Routes.home, startup: refreshed, session: const AsyncData(SignedOut())), Routes.welcome);
  });

  test('blocks builds below the minimum version', () {
    final old = AsyncData(Startup(config: config, installedVersion: '2.0.0', version: version('2.1.0', '2.1.0')));
    expect(go(Routes.home, startup: old, session: const AsyncData(SignedIn(complete))), Routes.update);
    final newer = AsyncData(Startup(config: config, installedVersion: '2.0.0', version: version('1.9.0', '2.1.0')));
    expect(newer.value.updateAvailable, isTrue);
    expect(go(Routes.home, startup: newer, session: const AsyncData(SignedIn(complete))), isNull);
  });

  test('keeps signed-out customers on the sign-in screens', () {
    expect(go(Routes.home, session: const AsyncData(SignedOut())), Routes.welcome);
    expect(go(Routes.login, session: const AsyncData(SignedOut())), isNull);
    expect(go(Routes.loginCode, session: const AsyncData(SignedOut())), isNull);
  });

  test('signed-out visitors can browse prices without an account (App Review 5.1.1(v))', () {
    const out = AsyncData<Session>(SignedOut());
    expect(go(Routes.book, session: out), isNull);
    expect(go(Routes.bookSearch, session: out), isNull);
    // Booking itself still needs an account.
    expect(go(Routes.basket, session: out), Routes.welcome);
    expect(go(Routes.schedule, session: out), Routes.welcome);
    expect(go(Routes.checkout, session: out), Routes.welcome);
    expect(go(Routes.orders, session: out), Routes.welcome);
  });

  test('booking is two steps: the basket, then /basket/checkout; the old schedule path is only a redirect target', () {
    expect(Routes.checkout, '/basket/checkout');
    expect(Routes.guestRoutes, isNot(contains(Routes.checkout)));
    const signedIn = AsyncData<Session>(SignedIn(complete));
    expect(go(Routes.checkout, session: signedIn, addresses: const AsyncData([home])), isNull);
  });

  test('a signed-in customer browsing prices stays there', () {
    expect(go(Routes.book, session: const AsyncData(SignedIn(complete)), addresses: const AsyncData([home])), isNull);
  });

  test('stays on the code screen while the session starts', () {
    expect(go(Routes.loginCode, session: const AsyncLoading()), isNull);
  });

  test('asks for a name before the tabs', () {
    expect(go(Routes.home, session: const AsyncData(SignedIn(incomplete))), Routes.setupName);
    expect(go(Routes.loginCode, session: const AsyncData(SignedIn(complete))), Routes.home);
    expect(go(Routes.orders, session: const AsyncData(SignedIn(complete))), isNull);
  });

  test('customers without an address go straight to Home, and can browse, fill a basket and open checkout', () {
    const none = AsyncData<List<AddressDto>>([]);
    const signedIn = AsyncData<Session>(SignedIn(complete));
    for (final from in [Routes.launch, Routes.welcome, Routes.loginCode, Routes.setupName]) {
      expect(go(from, session: signedIn, addresses: none), Routes.home, reason: from);
    }
    for (final open in [Routes.home, Routes.orders, Routes.book, Routes.basket, Routes.checkout, Routes.addressPin, Routes.addressDetails, Routes.addressSearch]) {
      expect(go(open, session: signedIn, addresses: none), isNull, reason: open);
    }
  });

  group('the mobile number step after a sign-in without one (Google, Apple)', () {
    const none = AsyncData<List<AddressDto>>([]);
    const google = AsyncData<Session>(SignedIn(Profile(id: 'g1', name: 'Gina', isComplete: true)));

    test('comes before Home, once', () {
      expect(go(Routes.loginCode, session: google, addresses: none), Routes.setupPhone);
      expect(go(Routes.home, session: google, addresses: none), Routes.setupPhone);
      expect(go(Routes.setupPhone, session: google, addresses: none), isNull);
      // Saved or "Not now": on to Home, and never back.
      expect(go(Routes.setupPhone, session: google, addresses: none, phoneAsked: true), Routes.home);
      expect(go(Routes.home, session: google, addresses: none, phoneAsked: true), isNull);
    });

    test('is skipped by customers who have a number, and by those already using the app', () {
      expect(go(Routes.loginCode, session: const AsyncData(SignedIn(complete)), addresses: none), Routes.home);
      expect(go(Routes.setupPhone, session: const AsyncData(SignedIn(complete)), addresses: none), Routes.home);
      expect(go(Routes.home, session: google), isNull, reason: 'a saved address: checkout asks for the number');
    });

    test('comes after the name', () {
      const noName = AsyncData<Session>(SignedIn(Profile(id: 'a1', isComplete: false)));
      expect(go(Routes.home, session: noName, addresses: none), Routes.setupName);
    });
  });

  test('waits for addresses before showing the tabs, and reports a failure', () {
    const signedIn = AsyncData<Session>(SignedIn(complete));
    expect(go(Routes.home, session: signedIn, addresses: const AsyncLoading()), Routes.launch);
    expect(go(Routes.home, session: signedIn, addresses: const AsyncError(ApiFailure(ApiFailureKind.offline), StackTrace.empty)), Routes.unavailable);
  });

  test('a failed address list can be retried from the error screen, then the customer moves on', () async {
    const signedIn = AsyncData<Session>(SignedIn(complete));
    // The list failed while the name screen was up; Retry reloads it.
    var first = true;
    final provider = FutureProvider<List<AddressDto>>(
      (ref) => first ? Future.error(const ApiFailure(ApiFailureKind.offline)) : Completer<List<AddressDto>>().future,
    );
    final container = ProviderContainer(retry: (_, _) => null);
    addTearDown(container.dispose);
    container.listen(provider, (_, _) {});
    await expectLater(container.read(provider.future), throwsA(isA<ApiFailure>()));
    final failed = container.read(provider);
    // Just saved the name: the failure shows the error screen.
    expect(go(Routes.setupName, session: signedIn, addresses: failed), Routes.unavailable);
    first = false;
    container.invalidate(provider);
    final retrying = container.read(provider);
    expect(retrying.isLoading && retrying.hasError, isTrue);
    // While it retries the error screen stays up, then the customer moves on.
    expect(go(Routes.unavailable, session: signedIn, addresses: retrying), isNull);
    expect(go(Routes.unavailable, session: signedIn, addresses: const AsyncData([])), Routes.home);
    expect(go(Routes.unavailable, session: signedIn), Routes.home);
  });

  /// A provider state that is loading again while still holding [previous], as a rebuilt provider's is.
  Future<AsyncValue<List<AddressDto>>> reloadingFrom(List<AddressDto> previous) async {
    var first = true;
    final provider = FutureProvider<List<AddressDto>>((ref) => first ? Future.value(previous) : Completer<List<AddressDto>>().future);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.listen(provider, (_, _) {});
    await container.read(provider.future);
    first = false;
    container.invalidate(provider);
    return container.read(provider);
  }

  test('a returning customer does not look new while their addresses reload after sign-in', () async {
    const signedIn = AsyncData<Session>(SignedIn(complete));
    // The list is still the empty one from before sign-in, and the real one is on its way.
    final reloading = await reloadingFrom(const []);
    expect(reloading.isLoading, isTrue);
    expect(reloading.value, isEmpty);
    expect(go(Routes.loginCode, session: signedIn, addresses: reloading), Routes.launch);
    const google = AsyncData<Session>(SignedIn(Profile(id: 'g1', name: 'Gina', isComplete: true)));
    expect(go(Routes.loginCode, session: google, addresses: reloading), Routes.launch, reason: 'not asked for a number yet');
    expect(go(Routes.launch, session: signedIn, addresses: reloading), isNull);
    // Once it arrives, they go straight to the tabs.
    expect(go(Routes.launch, session: signedIn), Routes.home);
    // A refresh that keeps showing saved addresses does not flash the launch screen.
    final refreshing = await reloadingFrom(const [home]);
    expect(go(Routes.home, session: signedIn, addresses: refreshing), isNull);
  });

  test('addressesRouteKey: loading and failing re-run the redirect, saving an address does not', () async {
    expect(addressesRouteKey(const AsyncData([])), addressesRouteKey(const AsyncData([home])));
    final keys = {
      addressesRouteKey(const AsyncData([])),
      addressesRouteKey(const AsyncLoading()),
      addressesRouteKey(const AsyncError(ApiFailure(ApiFailureKind.offline), StackTrace.empty)),
      addressesRouteKey(await reloadingFrom(const [])),
    };
    expect(keys, hasLength(4));
  });

  test('shows the paused screen for disabled accounts', () {
    expect(go(Routes.home, session: const AsyncData(AccountPaused())), Routes.paused);
  });

  group('sessionRouteKey: when the router re-runs its redirect', () {
    const google = Profile(id: 'g1', name: 'Gina', isComplete: true);
    const googleWithPhone = Profile(id: 'g1', phone: '+919000000042', name: 'Gina', isComplete: true);

    test('adding a verified number, or saving a name, does not change it (no screen is rebuilt under the customer)', () {
      expect(sessionRouteKey(const AsyncData(SignedIn(google))), sessionRouteKey(const AsyncData(SignedIn(googleWithPhone))));
      expect(
        sessionRouteKey(const AsyncData(SignedIn(complete))),
        sessionRouteKey(const AsyncData(SignedIn(Profile(id: 'u1', phone: '+919876543210', name: 'Priya S', isComplete: true)))),
      );
    });

    test('signing in or out, finishing the profile, a pause, and loading all do', () {
      final keys = {
        sessionRouteKey(const AsyncData(SignedOut())),
        sessionRouteKey(const AsyncData(SignedIn(incomplete))),
        sessionRouteKey(const AsyncData(SignedIn(complete))),
        sessionRouteKey(const AsyncData(AccountPaused())),
        sessionRouteKey(const AsyncData(WrongApp())),
        sessionRouteKey(const AsyncLoading<Session>()),
        sessionRouteKey(AsyncError<Session>(Exception('offline'), StackTrace.empty)),
      };
      expect(keys, hasLength(7));
    });
  });
}

