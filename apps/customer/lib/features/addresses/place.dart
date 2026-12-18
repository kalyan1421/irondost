import 'package:geocoding/geocoding.dart' as geo;

import '../../l10n/l10n.dart';

/// A place on the map, as far as the device's geocoder could describe it.
/// Fields the geocoder couldn't fill are null; the address form asks for what's missing.
class Place {
  const Place({
    required this.latitude,
    required this.longitude,
    this.street,
    this.area,
    this.city,
    this.state,
    this.pincode,
  });

  final double latitude;
  final double longitude;
  final String? street;

  /// Neighbourhood, e.g. Banjara Hills.
  final String? area;
  final String? city;
  final String? state;
  final String? pincode;

  static final _pincode = RegExp(r'^[1-9]\d{5}$');

  /// An Open Location Code such as 9FPP+2M5, which means nothing to a pickup rider.
  static final _plusCode = RegExp(
    r'^[23456789CFGHJMPQRVWX]{2,8}\+[23456789CFGHJMPQRVWX]{0,3}\b',
    caseSensitive: false,
  );

  factory Place.fromPlacemark(
    geo.Placemark p, {
    required double latitude,
    required double longitude,
  }) {
    String? clean(String? s) {
      final t = s?.trim();
      return (t == null || t.isEmpty) ? null : t;
    }

    final postal = clean(p.postalCode)?.replaceAll(RegExp(r'\s'), '');
    final subLocality = clean(p.subLocality);
    final city = clean(p.locality) ?? clean(p.subAdministrativeArea);
    final state = clean(p.administrativeArea);
    // Android often puts the whole address, or a Plus Code, where the street should be: keep only the street part.
    String? tidy(String? line) {
      final value = clean(line);
      if (value == null) return null;
      String key(String s) => s.toLowerCase().replaceAll(RegExp(r'[\s.]'), '');
      final known = {
        for (final s in [
          city,
          state,
          clean(p.country),
          clean(p.subAdministrativeArea),
        ])
          if (s != null) key(s),
      };
      final seen = <String>{};
      final parts = [
        for (final part in value.split(','))
          if (part.trim() case final t
              when t.isNotEmpty &&
                  !_plusCode.hasMatch(t) &&
                  !known.contains(key(t)) &&
                  !RegExp(r'\b\d{6}\b').hasMatch(t) &&
                  seen.add(key(t)))
            t,
      ];
      // The neighbourhood is shown beside the street, but a spot named only after it keeps that name.
      final withoutArea = [
        for (final t in parts)
          if (subLocality == null || key(t) != key(subLocality)) t,
      ];
      final kept = withoutArea.isEmpty ? parts : withoutArea;
      return kept.isEmpty ? null : kept.join(', ');
    }

    // iOS often names a spot after its neighbourhood: don't show or save it twice.
    final street = tidy(p.thoroughfare) ?? tidy(p.street) ?? tidy(p.name);
    return Place(
      latitude: latitude,
      longitude: longitude,
      street: street,
      area: subLocality == street ? null : subLocality,
      city: city,
      state: state,
      pincode: postal != null && _pincode.hasMatch(postal) ? postal : null,
    );
  }

  /// "Road No. 12, Banjara Hills": the first line of the confirm sheet.
  String get title {
    final parts = <String>[?street, if (area != null && area != street) area!];
    if (parts.isNotEmpty) return parts.join(', ');
    return city ?? appStrings.placeSelectedLocation;
  }

  /// "Hyderabad, Telangana 500034": the second line.
  String get subtitle {
    final region = [?city, ?state].join(', ');
    return [region, ?pincode].where((s) => s.isNotEmpty).join(' ');
  }

  /// What the API needs to save an address (street, city, state and a 6-digit PIN code).
  bool get isComplete =>
      street != null && city != null && state != null && pincode != null;

  Place copyWith({
    String? street,
    String? area,
    String? city,
    String? state,
    String? pincode,
  }) => Place(
    latitude: latitude,
    longitude: longitude,
    street: street ?? this.street,
    area: area ?? this.area,
    city: city ?? this.city,
    state: state ?? this.state,
    pincode: pincode ?? this.pincode,
  );
}
