import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/api/export.dart';
import '../features/auth/session.dart';
import '../features/startup/startup.dart';
import 'routes.dart';

/// Where the app should be, given startup and session state. Pure, so it is unit-tested.
///
/// Order: API reachable → build still supported → signed in → profile complete → asked for a number once → tabs.
///
/// A pickup address is not needed to look around: until 24 Dec 2026 it was, and most people who joined never got past that
/// screen. It is asked for when the customer books (checkout).
///
/// [addresses] is only consulted once the customer is signed in with a complete profile. [phoneAsked] is whether this
/// customer has already been asked for a mobile number after signing in (added it, or said "Not now").
String? redirectFor({
  required AsyncValue<Startup> startup,
  required AsyncValue<Session> session,
  required AsyncValue<List<AddressDto>> addresses,
  required bool phoneAsked,
  required String location,
}) {
  // Policies remain readable before sign-in, including during an API outage.
  // (Prices are open to guests too: see [Routes.guestRoutes] below.)
  if (Routes.publicLegalRoutes.contains(location)) return null;

  String? to(String target) => location == target ? null : target;

  // While a retry runs from the error screen, stay there (its button shows the spinner).
  if (location == Routes.unavailable &&
      (startup.isLoading || session.isLoading) &&
      (startup.hasError || session.hasError)) {
    return null;
  }
  if (startup.hasError && !startup.isLoading && !startup.hasValue) {
    return to(Routes.unavailable);
  }
  final config = startup.value;
  if (config == null) return to(Routes.launch);
  if (config.updateRequired) return to(Routes.update);

  if (session.hasError && !session.isLoading) return to(Routes.unavailable);
  final s = session.value;
  if (s == null || (session.isLoading && s is! SignedOut)) {
    // Keep the code screen up while the session starts after a correct code.
    return location == Routes.loginCode ? null : to(Routes.launch);
  }

  return switch (s) {
    SignedOut() || WrongApp() =>
      Routes.signedOutRoutes.contains(location) || Routes.guestRoutes.contains(location) ? null : Routes.welcome,
    AccountPaused() => to(Routes.paused),
    SignedIn(:final profile) when !profile.isComplete => to(Routes.setupName),
    SignedIn(:final profile) => _signedIn(addresses, location, askPhone: !profile.hasPhone && !phoneAsked),
  };
}

/// What [redirectFor] looks at in the session. The router re-runs its redirect only when this changes: any other change to
/// the session (a new name, a number just verified) must not rebuild the screens the customer is on.
Object sessionRouteKey(AsyncValue<Session> session) => (
      session.isLoading,
      session.hasError,
      switch (session.value) {
        null => 'none',
        SignedOut() => 'out',
        WrongApp() => 'wrong-app',
        AccountPaused() => 'paused',
        SignedIn(:final profile) => profile.isComplete ? 'in' : 'incomplete',
      },
    );

/// The same for the saved addresses: only whether they have loaded matters here. Saving an address must not re-run the
/// redirect, which would lose the way back to the screen that asked for it (checkout).
Object addressesRouteKey(AsyncValue<List<AddressDto>> addresses) => (addresses.isLoading, addresses.hasError, addresses.hasValue);

String? _signedIn(AsyncValue<List<AddressDto>> addresses, String location, {required bool askPhone}) {
  if (addresses.hasError) {
    // A retry from the error screen keeps it up (its button shows the spinner) until the list arrives or fails again.
    if (!addresses.isLoading || location == Routes.unavailable) {
      return location == Routes.unavailable ? null : Routes.unavailable;
    }
  }
  // Right after sign-in the list is still the empty one from when nobody was signed in, while the real one loads.
  // Treat that as not loaded yet: otherwise a returning customer looks new, and Home says "Add an address".
  final list = addresses.isLoading && (addresses.value?.isEmpty ?? true)
      ? null
      : addresses.value;
  if (list == null) return location == Routes.launch ? null : Routes.launch;
  // Google and Apple give no number, and the pickup partner needs one. Asked once, of new customers only: someone with a
  // saved address already uses the app, and checkout asks them.
  if (askPhone && list.isEmpty) return location == Routes.setupPhone ? null : Routes.setupPhone;
  final leaving = Routes.signedOutRoutes.contains(location) || Routes.gateRoutes.contains(location);
  return leaving ? Routes.home : null;
}
