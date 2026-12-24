import '../../data/api_client.dart';
import 'place.dart';

enum PinMode {
  /// Pick a spot, then fill in the details and save a new address.
  newAddress,

  /// Move an existing address: confirming returns the new [Place] to the form.
  changeLocation,
}

class PinArgs {
  const PinArgs({this.initial, this.mode = PinMode.newAddress, this.returnTo});

  final Place? initial;
  final PinMode mode;

  /// Where to go after saving. Null: back to the screen that asked for the address (Home, checkout).
  final String? returnTo;
}

/// What the address form edits: the geocoded place, or an existing saved address.
class AddressDraft {
  const AddressDraft({
    this.latitude,
    this.longitude,
    this.street,
    this.area,
    this.city,
    this.state,
    this.pincode,
    this.houseNo = '',
    this.building = '',
    this.landmark = '',
    this.label = 'Home', // l10n-ignore: stored label value
    this.isPrimary = false,
  });

  factory AddressDraft.fromPlace(Place p) => AddressDraft(
        latitude: p.latitude,
        longitude: p.longitude,
        street: p.street,
        area: p.area,
        city: p.city,
        state: p.state,
        pincode: p.pincode,
      );

  factory AddressDraft.fromAddress(AddressDto a) => AddressDraft(
        latitude: a.latitude?.toDouble(),
        longitude: a.longitude?.toDouble(),
        street: a.street,
        area: a.area,
        city: a.city,
        state: a.state,
        pincode: a.pincode,
        houseNo: a.houseNo,
        building: a.building ?? '',
        landmark: a.landmark ?? '',
        label: a.label,
        isPrimary: a.isPrimary,
      );

  final double? latitude;
  final double? longitude;
  final String? street;
  final String? area;
  final String? city;
  final String? state;
  final String? pincode;
  final String houseNo;
  final String building;
  final String landmark;
  final String label;
  final bool isPrimary;

  /// Same details at a new map position.
  AddressDraft movedTo(Place p) => AddressDraft(
        latitude: p.latitude,
        longitude: p.longitude,
        street: p.street ?? street,
        area: p.area ?? area,
        city: p.city ?? city,
        state: p.state ?? state,
        pincode: p.pincode ?? pincode,
        houseNo: houseNo,
        building: building,
        landmark: landmark,
        label: label,
        isPrimary: isPrimary,
      );

  /// "Road No. 12, Banjara Hills".
  String get title => [?street, if (area != null && area != street) area!].join(', ');

  String get subtitle => [
        [?city, ?state].join(', '),
        ?pincode,
      ].where((s) => s.isNotEmpty).join(' ');
}

class FormArgs {
  const FormArgs({required this.draft, this.existingId, this.returnTo, this.tellMe = false});

  final AddressDraft draft;

  /// Set when editing a saved address.
  final String? existingId;

  /// See [PinArgs.returnTo]. Without one, a saved address is popped to the map, which closes with it.
  final String? returnTo;

  /// The customer chose "Tell me when you're here" for a place outside the service area: once the address is saved, ask to be
  /// told when IronDost starts serving it.
  final bool tellMe;
}
