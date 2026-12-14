import 'package:flutter/foundation.dart';

import '../../l10n/l10n.dart';

const int maxInsightsRangeDays = 180;
const int lapsedCustomersPageSize = 20;

final RegExp _isoDatePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

@immutable
class InsightsDateRange {
  const InsightsDateRange({required this.from, required this.to});

  final String from;
  final String to;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is InsightsDateRange && other.from == from && other.to == to);
  }

  @override
  int get hashCode => Object.hash(from, to);
}

DateTime? parseIsoCalendarDateUtcNoon(String raw) {
  final match = _isoDatePattern.firstMatch(raw.trim());
  if (match == null) return null;
  final year = int.tryParse(match.group(1)!);
  final month = int.tryParse(match.group(2)!);
  final day = int.tryParse(match.group(3)!);
  if (year == null || month == null || day == null) return null;
  final candidate = DateTime.utc(year, month, day, 12);
  if (candidate.year != year ||
      candidate.month != month ||
      candidate.day != day) {
    return null;
  }
  return candidate;
}

String formatUtcDateIso(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String addIsoCalendarDays(String isoDate, int deltaDays) {
  final parsed =
      parseIsoCalendarDateUtcNoon(isoDate) ?? DateTime.utc(2026, 12, 10, 12);
  final shifted = DateTime.utc(
    parsed.year,
    parsed.month,
    parsed.day + deltaDays,
    12,
  );
  return formatUtcDateIso(shifted);
}

int spanIsoCalendarDays(String from, String to) {
  final start = parseIsoCalendarDateUtcNoon(from);
  final end = parseIsoCalendarDateUtcNoon(to);
  if (start == null || end == null) return 0;
  return (end.difference(start).inHours / 24).round() + 1;
}

InsightsDateRange presetInsightsRange(String todayIso, int days) {
  return InsightsDateRange(
    from: addIsoCalendarDays(todayIso, -(days - 1)),
    to: todayIso,
  );
}

String? validateInsightsDateRange(
  String from,
  String to,
  AppLocalizations l10n,
) {
  final start = parseIsoCalendarDateUtcNoon(from);
  final end = parseIsoCalendarDateUtcNoon(to);
  if (start == null || end == null || from.compareTo(to) > 0) {
    return l10n.insightsRangeOrderError;
  }
  if (spanIsoCalendarDays(from, to) > maxInsightsRangeDays) {
    return l10n.insightsRangeTooLongError;
  }
  return null;
}

String formatInsightsPercent(num? rate) {
  if (rate == null) return '–';
  return '${(rate * 100).round()}%';
}
