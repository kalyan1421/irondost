import 'dart:async';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:irondost_customer/features/addresses/location_service.dart';
import 'package:irondost_customer/features/addresses/place.dart';

/// The phone's own address lookup, answering as told. A null answer never comes back, as the Android 13+ plugin does when
/// the lookup fails.
class _Lookup implements geo.Geocoding {
  final asked = <String>[];
  Map<String, List<geo.Location>?> found = {};
  Object? searchError;

  /// How many address lookups stay silent before one answers.
  int silent = 0;
  int described = 0;
  List<geo.Placemark>? marks = const [geo.Placemark(thoroughfare: 'Road No. 12', locality: 'Hyderabad', administrativeArea: 'Telangana', postalCode: '500074')];

  @override
  Future<List<geo.Location>> locationFromAddress(String address, {Locale? locale}) async {
    asked.add(address);
    if (searchError != null) throw searchError!;
    final answer = found.containsKey(address) ? found[address] : const <geo.Location>[];
    return answer ?? await Completer<List<geo.Location>>().future;
  }

  @override
  Future<List<geo.Placemark>> placemarkFromCoordinates(double latitude, double longitude, {Locale? locale}) async =>
      (described++ < silent ? null : marks) ?? await Completer<List<geo.Placemark>>().future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Lookup lookup;
  late DeviceLocationService service;
  final here = geo.Location(latitude: 17.35, longitude: 78.55, timestamp: DateTime(2026, 12, 24));

  setUp(() {
    lookup = _Lookup();
    service = DeviceLocationService(geocoding: lookup);
  });

  testWidgets('a spot the phone never describes is still a place: the form asks for the rest', (tester) async {
    lookup.marks = null;
    Place? place;
    unawaited(service.reverse(17.35, 78.55).then((p) => place = p));
    await tester.pump(const Duration(seconds: 5));
    expect(place, isNull);
    await tester.pump(DeviceLocationService.lookupLimit);
    expect(place?.latitude, 17.35);
    expect(place?.isComplete, isFalse);
  });

  testWidgets('a lookup that stays silent is asked once more, and that answer is used', (tester) async {
    lookup.silent = 1;
    Place? place;
    unawaited(service.reverse(17.35, 78.55).then((p) => place = p));
    await tester.pump(const Duration(seconds: 2));
    expect(place, isNull);
    await tester.pump(DeviceLocationService.askAgainAfter);
    await tester.pump();
    expect(place?.pincode, '500074');
    expect(lookup.described, 2);
  });

  testWidgets('a lookup that answers is asked only once', (tester) async {
    expect((await service.reverse(17.35, 78.55))?.pincode, '500074');
    await tester.pump(DeviceLocationService.lookupLimit);
    expect(lookup.described, 1);
  });

  testWidgets('a search that never answers fails, so the screen can say so', (tester) async {
    lookup.found = {'Kothapet, Hyderabad, India': null};
    Object? error;
    unawaited(service.search('Kothapet').then<void>((_) {}, onError: (Object e) => error = e));
    await tester.pump(DeviceLocationService.lookupLimit);
    expect(error, isA<TimeoutException>());
  });

  test('looks in Hyderabad first, and anywhere in India only when that finds nothing', () async {
    lookup.found = {'Kothapet, Hyderabad, India': [here]};
    expect((await service.search('Kothapet')).single.pincode, '500074');
    expect(lookup.asked, ['Kothapet, Hyderabad, India']);

    lookup.asked.clear();
    lookup.found = {'Warangal, India': [here]};
    expect(await service.search('Warangal'), hasLength(1));
    expect(lookup.asked, ['Warangal, Hyderabad, India', 'Warangal, India']);
  });

  test('a search that names Hyderabad is asked once, as typed', () async {
    expect(await service.search('LB Nagar, Hyderabad'), isEmpty);
    expect(lookup.asked, ['LB Nagar, Hyderabad, India']);
  });

  test('an iPhone that reports "nothing found" as an error means no matches', () async {
    lookup.searchError = Exception('GeocodeAddressError');
    expect(await service.search('zzzzz'), isEmpty);
  });
}
