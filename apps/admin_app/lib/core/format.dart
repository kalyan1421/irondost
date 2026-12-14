import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/api/export.dart';
import '../l10n/l10n.dart';
import 'phone.dart';

/// Injectable clock so IST date calculations are deterministic in tests.
final istClockProvider = Provider<DateTime Function()>((_) => DateTime.now);

const Duration _istOffset = Duration(hours: 5, minutes: 30);

final NumberFormat _rupeeWholeFmt = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);

final NumberFormat _rupeePaiseFmt = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 2,
);

final DateFormat _shortCalendarDateFmt = DateFormat('EEE, d MMM');
final DateFormat _fullDateFmt = DateFormat('d MMM yyyy');

/// Converts any [DateTime] instant into India Standard Time (`Asia/Kolkata`, `UTC+05:30`).
DateTime toIst(DateTime instant) => instant.toUtc().add(_istOffset);

/// Today's business calendar date in IST (`Asia/Kolkata`) as `YYYY-MM-DD`, independent of device timezone.
String istToday([DateTime? now]) {
  final ist = toIst(now ?? DateTime.now());
  final y = ist.year.toString().padLeft(4, '0');
  final m = ist.month.toString().padLeft(2, '0');
  final d = ist.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Formats paise into Indian rupees (`₹1,234` or `₹1,234.50`), dropping `.00` on whole rupees like web `format.ts`.
String formatRupees(num paise) {
  final rupees = paise / 100;
  return paise % 100 == 0
      ? _rupeeWholeFmt.format(rupees)
      : _rupeePaiseFmt.format(rupees);
}

/// Formats a delivery/travel fee: rupee amount when positive, or "Free" when zero.
String formatTravelCharge(num paise, AppLocalizations l10n) {
  return paise > 0 ? formatRupees(paise) : l10n.commonFree;
}

/// Formats an E.164 phone as `+91 98765 43210`, or "No number yet" when absent.
String formatPhone(String? phone, AppLocalizations l10n) {
  final trimmed = phone?.trim();
  if (trimmed == null || trimmed.isEmpty) {
    return l10n.commonNoNumberYet;
  }
  return IndianPhone.display(trimmed);
}

/// Builds a `tel:` [Uri] for dialing [phone], or `null` when no phone is present.
Uri? buildTelUri(String? phone) {
  final trimmed = phone?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  final normalized = IndianPhone.normalize(trimmed);
  final dialTarget = normalized ?? trimmed.replaceAll(RegExp(r'[^\d+]'), '');
  if (dialTarget.isEmpty) return null;
  return Uri(scheme: 'tel', path: dialTarget);
}

/// Builds a Google Maps search [Uri] from `latitude,longitude` when both exist,
/// or from the formatted address text otherwise (matching web `AddressBlock`).
Uri buildDirectionsUri(OrderAddressDto address) {
  final lat = address.latitude;
  final lng = address.longitude;
  if (lat != null && lng != null) {
    return Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );
  }
  return Uri.https('www.google.com', '/maps/search/', <String, String>{
    'api': '1',
    'query': address.formatted,
  });
}

/// Short locality/area label for Today cards and rows.
String addressAreaLabel(OrderAddressDto address) {
  final area = address.area?.trim();
  if (area != null && area.isNotEmpty) return area;
  final street = address.street.trim();
  if (street.isNotEmpty) return street;
  return address.city.trim();
}

/// Formats a `YYYY-MM-DD` business date as `"Mon, 5 Oct"`.
String formatCalendarDate(String isoDate) {
  final parsed = DateTime.tryParse('${isoDate}T12:00:00Z');
  if (parsed == null) return isoDate;
  return _shortCalendarDateFmt.format(parsed);
}

/// Formats an instant as `"2 Oct 2026"` in IST.
String formatIstDate(DateTime instant) {
  return _fullDateFmt.format(toIst(instant));
}

/// Formats an instant as `"2 Oct 2026, 2:45 pm"` in IST, matching web `dateTime()`.
String formatIstDateTime(DateTime instant) {
  final ist = toIst(instant);
  final hour12 = ist.hour % 12 == 0 ? 12 : ist.hour % 12;
  final minute = ist.minute.toString().padLeft(2, '0');
  final meridiem = ist.hour < 12 ? 'am' : 'pm';
  return '${_fullDateFmt.format(ist)}, $hour12:$minute $meridiem';
}

/// Parses the start and end minutes-from-midnight from a slot label like `"07:00–11:00"`.
/// Falls back to the [TimeSlot] enum rank so sorting is always deterministic.
({int startMinutes, int endMinutes}) parseSlotRange(
  String slotLabel,
  TimeSlot fallbackSlot,
) {
  final match = RegExp(r'(\d{1,2}):(\d{2})\s*[–-]\s*(\d{1,2}):(\d{2})')
      .firstMatch(slotLabel.trim());
  if (match != null) {
    final sh = int.parse(match.group(1)!);
    final sm = int.parse(match.group(2)!);
    final eh = int.parse(match.group(3)!);
    final em = int.parse(match.group(4)!);
    return (startMinutes: sh * 60 + sm, endMinutes: eh * 60 + em);
  }
  return switch (fallbackSlot) {
    TimeSlot.morning => (startMinutes: 7 * 60, endMinutes: 11 * 60),
    TimeSlot.noon => (startMinutes: 11 * 60, endMinutes: 16 * 60),
    TimeSlot.evening => (startMinutes: 16 * 60, endMinutes: 20 * 60),
    TimeSlot.$unknown => (startMinutes: 24 * 60, endMinutes: 24 * 60),
  };
}

/// Physical unit summary matching web `quantitySummary()`: keeps kg separate from pieces/pairs/sets.
String formatQuantitySummary(List<OrderItemDto> items, AppLocalizations l10n) {
  final totals = <ItemUnit, num>{};
  for (final item in items) {
    totals[item.unit] = (totals[item.unit] ?? 0) + item.quantity;
  }
  final parts = <String>[];
  for (final entry in totals.entries) {
    final n = entry.value;
    final label = n % 1 == 0 ? n.toInt().toString() : n.toString();
    parts.add(switch (entry.key) {
      ItemUnit.kg => l10n.unitKg(label),
      ItemUnit.pair =>
        n == 1 ? l10n.unitPairSingular(label) : l10n.unitPairPlural(label),
      ItemUnit.valueSet =>
        n == 1 ? l10n.unitSetSingular(label) : l10n.unitSetPlural(label),
      ItemUnit.piece || ItemUnit.$unknown =>
        n == 1 ? l10n.unitItemSingular(label) : l10n.unitItemPlural(label),
    });
  }
  return parts.join(' · ');
}
