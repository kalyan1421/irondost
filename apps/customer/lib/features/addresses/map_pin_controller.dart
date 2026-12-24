import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import 'address_repository.dart';
import 'location_service.dart';
import 'place.dart';

const _keep = Object();

class MapPinState {
  const MapPinState({
    this.place,
    this.resolving = false,
    this.area,
    this.areaCheckFailed = false,
    this.access = LocationAccess.unknown,
    this.locating = false,
    this.locateFailed = false,
  });

  /// The address under the pin.
  final Place? place;

  /// Looking up the address or checking the service area.
  final bool resolving;

  /// IronDost's answer for [place]; null until checked.
  final ServiceAreaCheckDto? area;

  /// The check couldn't run (offline). Saving is still allowed; the API checks again when booking.
  final bool areaCheckFailed;
  final LocationAccess access;
  final bool locating;

  /// The phone's location could not be used: no permission, location off, or no fix in time. The chosen place stays; the
  /// screen says why nothing moved. Cleared when another place is chosen.
  final bool locateFailed;

  bool get outsideArea => area != null && !area!.serviceable;
  bool get locationBlocked => access == LocationAccess.denied || access == LocationAccess.deniedForever || access == LocationAccess.serviceOff;

  MapPinState copyWith({
    Object? place = _keep,
    bool? resolving,
    Object? area = _keep,
    bool? areaCheckFailed,
    LocationAccess? access,
    bool? locating,
    bool? locateFailed,
  }) =>
      MapPinState(
        place: identical(place, _keep) ? this.place : place as Place?,
        resolving: resolving ?? this.resolving,
        area: identical(area, _keep) ? this.area : area as ServiceAreaCheckDto?,
        areaCheckFailed: areaCheckFailed ?? this.areaCheckFailed,
        access: access ?? this.access,
        locating: locating ?? this.locating,
        locateFailed: locateFailed ?? this.locateFailed,
      );
}

final mapPinProvider = NotifierProvider.autoDispose<MapPinController, MapPinState>(MapPinController.new);

/// Which place the pin is on, whether IronDost serves it, and whether the phone's location is usable.
class MapPinController extends Notifier<MapPinState> {
  /// Where the map opens when there is no saved place or location: LB Nagar, where we pick up. Resting there is not a choice.
  static const startLatitude = 17.3467;
  static const startLongitude = 78.5504;

  /// How long the service-area check may hold up Confirm. After that the customer goes on; the API checks again when booking.
  static const areaCheckLimit = Duration(seconds: 8);

  int _request = 0;

  @override
  MapPinState build() => const MapPinState();

  LocationService get _location => ref.read(locationServiceProvider);
  AddressRepository get _addresses => ref.read(addressRepositoryProvider);

  /// Starts on [place] (editing an address); otherwise nothing is chosen until the customer
  /// searches, moves the map or uses their location.
  Future<void> start(Place? place) async {
    if (place != null) await choose(place);
  }

  /// Asks for permission if needed, then moves to where the customer is. Returns that place, or null when it wasn't found or
  /// the customer chose another place meanwhile. [quiet]: without any pop-up of the phone's own.
  Future<Place?> useCurrentLocation({bool quiet = false}) async {
    final asked = _request;
    state = state.copyWith(locating: true, locateFailed: false);
    var access = LocationAccess.unknown;
    Place? place;
    try {
      access = await _location.requestAccess();
      // The customer may have left the screen while the permission prompt or GPS fix was pending.
      if (!ref.mounted) return null;
      if (access == LocationAccess.granted) {
        place = await _location.currentPlace(quiet: quiet);
        // Allowed, but no fix: that is not "blocked", so the screen offers to try again.
        if (place == null) access = LocationAccess.unknown;
      }
    } catch (_) {
      access = LocationAccess.unknown; // the phone's location service failed: same as no fix
    }
    if (!ref.mounted) return null;
    // They moved the pin or picked a search result while we looked: that is where they want the pickup.
    if (_request != asked) return null;
    state = state.copyWith(access: access, locating: false, locateFailed: place == null);
    if (place != null) await choose(place);
    return place;
  }

  /// The map stopped moving: describe the spot under the pin.
  Future<void> pinMoved(double latitude, double longitude) async {
    // Android reports the map settling on its opening view before anyone touches it: that is not the customer choosing that
    // spot (it once showed "We're not in Kachiguda yet" to people who had picked nothing).
    if (state.place == null && _atStart(latitude, longitude)) return;
    final request = ++_request;
    state = state.copyWith(resolving: true, locating: false);
    Place? place;
    try {
      place = await _location.reverse(latitude, longitude);
    } catch (_) {
      // The pin itself is enough to go on: the details form asks for the rest.
    }
    if (!ref.mounted || request != _request) return;
    await _resolved(place ?? Place(latitude: latitude, longitude: longitude), request);
  }

  /// A search result, a saved address, or the customer's location.
  Future<void> choose(Place place) async {
    final request = ++_request;
    state = state.copyWith(place: place, resolving: true, area: null, areaCheckFailed: false, locating: false, locateFailed: false);
    await _resolved(place, request);
  }

  Future<void> _resolved(Place place, int request) async {
    state = state.copyWith(place: place, resolving: true, area: null, areaCheckFailed: false);
    ServiceAreaCheckDto? area;
    var failed = false;
    try {
      area = await _addresses.checkArea(place).timeout(areaCheckLimit);
    } catch (_) {
      failed = true;
    }
    if (!ref.mounted || request != _request) return;
    state = state.copyWith(place: place, resolving: false, area: area, areaCheckFailed: failed);
  }
}

bool _atStart(double latitude, double longitude) =>
    (latitude - MapPinController.startLatitude).abs() < 1e-4 && (longitude - MapPinController.startLongitude).abs() < 1e-4;
