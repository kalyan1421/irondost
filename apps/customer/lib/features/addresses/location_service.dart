import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:geolocator/geolocator.dart';

import 'place.dart';

enum LocationAccess {
  unknown,
  granted,

  /// The customer said no this time; we can ask again.
  denied,

  /// Blocked in system settings; only Settings can change it.
  deniedForever,

  /// Location services are switched off on the phone.
  serviceOff,
}

/// Device location and address lookup. Uses the phone's own geocoder, so no map key is needed.
///
/// Every answer comes within a few seconds: a phone that cannot say where it is, or what is at a spot, must never leave the
/// customer waiting with nothing to tap.
abstract class LocationService {
  /// Checks (and, the first time, asks for) permission to use the phone's location.
  Future<LocationAccess> requestAccess();

  /// The customer's current position as a place, or null when it can't be found in time. On Android phones with Google's
  /// "Location Accuracy" off this may show Google's pop-up asking for it, once per call; [quiet] never does.
  Future<Place?> currentPlace({bool quiet = false});

  /// The address at a map position.
  Future<Place?> reverse(double latitude, double longitude);

  /// Addresses matching what the customer typed, best first. Throws [TimeoutException] when the phone gives no answer.
  Future<List<Place>> search(String query);

  Future<void> openSettings(LocationAccess access);
}

final locationServiceProvider = Provider<LocationService>((_) => DeviceLocationService());

class DeviceLocationService implements LocationService {
  DeviceLocationService({geo.Geocoding? geocoding}) : _geocoding = geocoding ?? geo.Geocoding();

  /// How long to wait for the phone's geocoder. On Android 13 and later the plugin never answers when a lookup fails, which
  /// left people on "Finding you…" for good (found 24 Dec 2026).
  static const lookupLimit = Duration(seconds: 6);

  /// A lookup normally answers in under a second. One that failed never will, so after this long we ask a second time.
  static const askAgainAfter = Duration(seconds: 3);

  final geo.Geocoding _geocoding;

  static bool get _onAndroid => defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<LocationAccess> requestAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) return LocationAccess.serviceOff;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    return switch (permission) {
      LocationPermission.whileInUse || LocationPermission.always => LocationAccess.granted,
      LocationPermission.deniedForever => LocationAccess.deniedForever,
      _ => LocationAccess.denied,
    };
  }

  @override
  Future<Place?> currentPlace({bool quiet = false}) async {
    // Indoors a precise fix often never comes. A rough one is enough to open the map on the right streets: the customer
    // moves the pin to their building anyway. The second try is always quiet: someone who just said "No thanks" to Google's
    // pop-up must not get it again. On Android it asks for a precise fix, as with that setting off only GPS can answer.
    final position =
        await _position(LocationAccuracy.high, const Duration(seconds: 8), quiet: quiet) ??
        await _position(_onAndroid ? LocationAccuracy.high : LocationAccuracy.medium, const Duration(seconds: 6), quiet: true);
    return position == null ? null : await reverse(position.latitude, position.longitude);
  }

  Future<Position?> _position(LocationAccuracy accuracy, Duration limit, {required bool quiet}) async {
    // Android's own location manager has no pop-up of its own; Google's (the default) may show one.
    final settings = _onAndroid
        ? AndroidSettings(accuracy: accuracy, timeLimit: limit, forceLocationManager: quiet)
        : LocationSettings(accuracy: accuracy, timeLimit: limit);
    try {
      return await Geolocator.getCurrentPosition(locationSettings: settings);
    } on Exception {
      return null; // no fix in time, or location was switched off meanwhile
    }
  }

  @override
  Future<Place?> reverse(double latitude, double longitude) async {
    try {
      final marks = await _ask(() => _geocoding.placemarkFromCoordinates(latitude, longitude));
      if (marks.isEmpty) return Place(latitude: latitude, longitude: longitude);
      return Place.fromPlacemark(marks.first, latitude: latitude, longitude: longitude);
    } on Exception {
      // No network, no answer, or the geocoder is throttling: the pin is still valid, the form asks for the rest.
      return Place(latitude: latitude, longitude: longitude);
    }
  }

  @override
  Future<List<Place>> search(String query) async {
    final text = query.trim();
    if (text.length < 3) return const [];
    // Hyderabad first: "Kothapet" alone is also a town in Andhra Pradesh. Anywhere in India only when that finds nothing.
    final lower = text.toLowerCase();
    final inIndia = lower.contains('india') ? text : '$text, India'; // l10n-ignore: geocoder query
    final inHyderabad = lower.contains('hyderabad') ? inIndia : '$text, Hyderabad, India'; // l10n-ignore: geocoder query
    for (final address in {inHyderabad, inIndia}) {
      final locations = await _locations(address);
      if (locations.isEmpty) continue;
      final places = await Future.wait([for (final l in locations.take(5)) reverse(l.latitude, l.longitude)]);
      return places.whereType<Place>().toList();
    }
    return const [];
  }

  /// Runs [lookup], and once more after [askAgainAfter] if it is still silent. The first answer counts, whichever it is from.
  Future<T> _ask<T>(Future<T> Function() lookup) async {
    final answer = Completer<T>();
    void ask() => lookup().then(
      (value) {
        if (!answer.isCompleted) answer.complete(value);
      },
      onError: (Object error, StackTrace stack) {
        if (!answer.isCompleted) answer.completeError(error, stack);
      },
    );
    ask();
    final again = Timer(askAgainAfter, ask);
    try {
      return await answer.future.timeout(lookupLimit);
    } finally {
      again.cancel();
    }
  }

  Future<List<geo.Location>> _locations(String address) async {
    try {
      return await _ask(() => _geocoding.locationFromAddress(address));
    } on TimeoutException {
      rethrow; // no answer at all: the screen says so and offers to try again, unlike an empty result
    } on Exception {
      return const []; // iPhones report an empty result as an error
    }
  }

  @override
  Future<void> openSettings(LocationAccess access) async {
    if (access == LocationAccess.serviceOff) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }
}
