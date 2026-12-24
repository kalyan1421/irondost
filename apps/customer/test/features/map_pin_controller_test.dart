import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/addresses/location_service.dart';
import 'package:irondost_customer/features/addresses/map_pin_controller.dart';
import 'package:irondost_customer/features/addresses/place.dart';

import '../helpers.dart';

void main() {
  late FakeLocation location;
  late FakeAddressRepository addresses;
  late ProviderContainer container;

  setUp(() {
    location = FakeLocation();
    addresses = FakeAddressRepository();
    container = ProviderContainer(
      overrides: [
        locationServiceProvider.overrideWithValue(location),
        addressRepositoryProvider.overrideWithValue(addresses),
      ],
    );
    addTearDown(container.dispose);
    // autoDispose: keep it alive for the test.
    container.listen(mapPinProvider, (_, _) {});
  });

  MapPinController pin() => container.read(mapPinProvider.notifier);
  MapPinState state() => container.read(mapPinProvider);

  test('uses the phone location and checks the service area', () async {
    final place = await pin().useCurrentLocation();
    expect(place?.street, 'Road No. 12');
    expect(state().place?.title, 'Road No. 12, Banjara Hills');
    expect(state().access, LocationAccess.granted);
    expect(state().outsideArea, isFalse);
    expect(state().resolving, isFalse);
    expect(addresses.checked.single.pincode, '500034');
  });

  test('leaving the screen while the permission prompt is open is harmless', () async {
    final held = ProviderContainer(overrides: [locationServiceProvider.overrideWithValue(location), addressRepositoryProvider.overrideWithValue(addresses)]);
    addTearDown(held.dispose);
    final subscription = held.listen(mapPinProvider, (_, _) {});
    location.holdAccess = Completer<LocationAccess>();

    final pending = held.read(mapPinProvider.notifier).useCurrentLocation();
    subscription.close(); // the screen is gone
    await Future<void>.delayed(Duration.zero);
    location.holdAccess!.complete(LocationAccess.granted);

    expect(await pending, isNull, reason: 'no state is written once nobody is watching');
    expect(addresses.checked, isEmpty);
  });

  test('flags a place outside the service area', () async {
    addresses.areaServiceable = false;
    await pin().useCurrentLocation();
    expect(state().outsideArea, isTrue);
    expect(state().area?.reason?.name, 'outsideRadius');
  });

  test('lets the customer save when the area check cannot run', () async {
    addresses.areaFails = true;
    await pin().useCurrentLocation();
    expect(state().place, isNotNull);
    expect(state().areaCheckFailed, isTrue);
    expect(state().outsideArea, isFalse, reason: 'the API checks again when booking');
  });

  test('explains denied, blocked and switched-off location', () async {
    for (final access in [LocationAccess.denied, LocationAccess.deniedForever, LocationAccess.serviceOff]) {
      location.access = access;
      expect(await pin().useCurrentLocation(), isNull);
      expect(state().access, access);
      expect(state().locationBlocked, isTrue);
      expect(state().locating, isFalse);
      expect(state().place, isNull);
    }
  });

  test('a location fix that times out is not "blocked"', () async {
    location.here = null;
    expect(await pin().useCurrentLocation(), isNull);
    expect(state().locationBlocked, isFalse);
    expect(state().locating, isFalse);
    expect(state().locateFailed, isTrue, reason: 'the screen says so and offers to try again');
  });

  test('a pin the customer moved while we looked for them stays where they put it', () async {
    location.holdHere = Completer<Place?>();
    final finding = pin().useCurrentLocation();
    await pin().pinMoved(17.36, 78.56);
    expect(state().locating, isFalse, reason: 'Confirm must not wait for a location nobody needs any more');
    location.holdHere!.complete(const Place(latitude: 17.40, longitude: 78.40));
    expect(await finding, isNull, reason: 'so the map does not jump');
    expect(state().place?.latitude, 17.36);
    expect(state().locateFailed, isFalse);
  });

  test('a phone whose location service breaks never leaves the customer on "Finding you…"', () async {
    location.failure = Exception('no Play services');
    expect(await pin().useCurrentLocation(), isNull);
    expect(state().locating, isFalse);
    expect(state().locateFailed, isTrue);
    // The map still works: the pin alone is enough to go on, and the form asks for the rest.
    await pin().pinMoved(17.35, 78.55);
    expect(state().place?.latitude, 17.35);
    expect(state().resolving, isFalse);
  });

  testWidgets('a service-area check that never answers stops holding up Confirm', (tester) async {
    addresses.holdArea = Completer<void>();
    unawaited(pin().choose(const Place(latitude: 17.35, longitude: 78.55, street: 'LB Nagar', pincode: '500074')));
    await tester.pump();
    expect(state().resolving, isTrue);
    await tester.pump(MapPinController.areaCheckLimit);
    expect(state().resolving, isFalse);
    expect(state().areaCheckFailed, isTrue);
    expect(state().outsideArea, isFalse);
  });

  test('describes the spot when the map stops moving', () async {
    await pin().pinMoved(17.5, 78.5);
    expect(location.reversed.single, (17.5, 78.5));
    expect(state().place?.latitude, 17.5);
  });

  test('ignores an older lookup that finishes after a newer one', () async {
    final slow = Completer<Place?>();
    location.holdReverse = slow;
    final first = pin().pinMoved(17.1, 78.1); // waits on [slow]
    location.holdReverse = null;
    await pin().pinMoved(17.2, 78.2);
    slow.complete(const Place(latitude: 17.1, longitude: 78.1, street: 'Old'));
    await first;
    expect(state().place?.latitude, 17.2);
  });

  test('starts on an existing address when editing', () async {
    await pin().start(const Place(latitude: 17.4, longitude: 78.4, street: 'Road No. 36', city: 'Hyderabad', state: 'Telangana', pincode: '500033'));
    expect(state().place?.street, 'Road No. 36');
    expect(addresses.checked, hasLength(1));
  });

  test('the map coming to rest where it started is not a choice: nothing is looked up or flagged', () async {
    await pin().pinMoved(MapPinController.startLatitude, MapPinController.startLongitude);
    expect(state().place, isNull, reason: 'the customer has not picked anywhere yet');
    expect(state().area, isNull);
    expect(addresses.checked, isEmpty);
  });

  test('moving the map away from where it started is a choice', () async {
    await pin().pinMoved(17.35, 78.55);
    expect(state().place, isNotNull);
    expect(addresses.checked, hasLength(1));
  });

  test('once a place is chosen, the starting view can be chosen too (the customer moved back to it)', () async {
    await pin().choose(const Place(latitude: 17.35, longitude: 78.55, street: 'LB Nagar', pincode: '500074'));
    await pin().pinMoved(MapPinController.startLatitude, MapPinController.startLongitude);
    expect(addresses.checked, hasLength(2));
  });

  test('tapping "use my location" while it is blocked is remembered, so the screen can say why nothing happened', () async {
    await pin().choose(const Place(latitude: 17.35, longitude: 78.55, street: 'LB Nagar', pincode: '500074'));
    location.access = LocationAccess.deniedForever;
    expect(await pin().useCurrentLocation(), isNull);
    expect(state().place?.street, 'LB Nagar', reason: 'the chosen place stays');
    expect(state().locateFailed, isTrue);

    await pin().choose(const Place(latitude: 17.36, longitude: 78.56, street: 'Kothapet', pincode: '500035'));
    expect(state().locateFailed, isFalse, reason: 'choosing another place clears it');
  });
}
