import 'package:intl/intl.dart';

import '../data/api/export.dart';
import '../l10n/l10n.dart';

extension SlotAvailability on SlotOptionDto {
  /// The window is open but has no place left. It is shown, disabled, as "Full" (a closed window is just closed).
  bool get isFull => reason == SlotUnavailableReason.full;
}

/// "Morning", "Afternoon", "Evening".
String slotName(TimeSlot slot) => switch (slot) {
      TimeSlot.morning => appStrings.slotsMorning,
      TimeSlot.noon => appStrings.slotsAfternoon,
      TimeSlot.evening => appStrings.slotsEvening,
      TimeSlot.$unknown => appStrings.slotsSlot,
    };

/// Slots run on India time whatever the phone's zone is.
DateTime _ist(DateTime instant) => instant.toUtc().add(const Duration(hours: 5, minutes: 30));

String _clock(int hour, int minute) => minute == 0 ? '${hour % 12 == 0 ? 12 : hour % 12}' : '${hour % 12 == 0 ? 12 : hour % 12}:${minute.toString().padLeft(2, '0')}'; // l10n-ignore: clock digits
String _meridiem(int hour) => hour < 12 ? appStrings.commonAm : appStrings.commonPm;

String _window(int startHour, int startMinute, int endHour, int endMinute) {
  final sameHalf = _meridiem(startHour) == _meridiem(endHour);
  return '${_clock(startHour, startMinute)}${sameHalf ? '' : ' ${_meridiem(startHour)}'} – ${_clock(endHour, endMinute)} ${_meridiem(endHour)}';
}

/// The window as people say it: "7 – 11 AM", "11 AM – 4 PM", "4 – 8 PM", "7:30 – 11 AM".
String slotWindow(SlotOptionDto slot) {
  final start = _ist(slot.startsAt);
  final end = _ist(slot.endsAt);
  return _window(start.hour, start.minute, end.hour, end.minute);
}

/// The same from an order's label, "16:00–20:00" (the API's own text). Anything else comes back as sent.
String windowFromLabel(String label) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})\s*[–-]\s*(\d{1,2}):(\d{2})$').firstMatch(label.trim());
  if (m == null) return label;
  return _window(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!), int.parse(m[4]!));
}

/// Keeps a time window together on one line. "4 – 8 PM" and "11 AM – 4 PM" are joined with no-break
/// spaces, so a long sentence wraps before the hours rather than in the middle of them ("4 – 8 /
/// PM"). The en dash needs more than a no-break space: Unicode allows a line break right after it,
/// so it is wrapped in word joiners (U+2060, which draw nothing). Only for text that is displayed:
/// the strings the API and the tests compare stay as they are.
/// The AM/PM words are whatever the current language uses (Telugu keeps "AM"/"PM"), plus the English ones.
String keepWindowTogether(String text) {
  final meridiems = {'AM', 'PM', appStrings.commonAm, appStrings.commonPm}.map(RegExp.escape).join('|');
  return text
      .replaceAll(' – ', '\u00A0\u2060–\u2060\u00A0')
      .replaceAllMapped(RegExp('(\\d) ($meridiems)'), (m) => '${m[1]}\u00A0${m[2]}');
}

/// "2026-10-03" as a calendar date. No time zone is involved: the API sends IST calendar days.
DateTime _day(String isoDate) => DateTime.parse(isoDate);

/// The date chip's top line: "Today", else "Sat".
String dayChipTop(String isoDate, {required String today}) => isoDate == today ? appStrings.commonToday : DateFormat('E').format(_day(isoDate));

/// The date chip's number: "3".
String dayChipNumber(String isoDate) => '${_day(isoDate).day}';

/// "Sat 3 Oct" ("Today 3 Oct" for [today]).
String dayLong(String isoDate, {String? today}) => isoDate == today ? appStrings.commonToday : DateFormat('EEE d MMM').format(_day(isoDate));

/// "Sat 3 Oct, 4 – 8 PM".
String slotSummary(SlotOptionDto slot, {String? today}) => '${dayLong(slot.date, today: today)}, ${slotWindow(slot)}';

/// Today's date in India, "2026-10-03", from the phone's clock. Only for wording ("today"); the API decides what is bookable.
String istToday([DateTime? now]) => DateFormat('yyyy-MM-dd').format((now ?? DateTime.now()).toUtc().add(const Duration(hours: 5, minutes: 30)));

/// "Thu 1 Oct" for an instant, on India time.
String istDayLabel(DateTime instant) => DateFormat('EEE d MMM').format(_ist(instant));

/// "Thu 1 Oct, 9:12 AM" for an instant, on India time.
String istDateTimeLabel(DateTime instant) {
  final t = _ist(instant);
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '${DateFormat('EEE d MMM').format(t)}, $hour:${t.minute.toString().padLeft(2, '0')} ${_meridiem(t.hour)}'; // l10n-ignore: clock digits
}

/// For the middle of a sentence: "today", "tomorrow", else "Sat 3 Oct". [today] is the India date, "2026-10-03".
String dayPhrase(String isoDate, {required String today}) {
  if (isoDate == today) return appStrings.slotsTodayInSentence;
  final tomorrow = DateFormat('yyyy-MM-dd').format(DateTime.parse(today).add(const Duration(days: 1)));
  return isoDate == tomorrow ? appStrings.slotsTomorrowInSentence : dayLong(isoDate);
}

/// The time on a notification: "3:52 PM" today, "Thu, 5:41 PM" this week, "26 Sep" before that. India time.
String notificationTime(DateTime at, {DateTime? now}) {
  final t = _ist(at);
  final n = _ist(now ?? DateTime.now());
  final days = DateTime.utc(n.year, n.month, n.day).difference(DateTime.utc(t.year, t.month, t.day)).inDays;
  final clock = '${t.hour % 12 == 0 ? 12 : t.hour % 12}:${t.minute.toString().padLeft(2, '0')} ${_meridiem(t.hour)}'; // l10n-ignore: clock digits
  if (days <= 0) return clock;
  if (days < 7) return '${DateFormat('EEE').format(t)}, $clock';
  return DateFormat('d MMM').format(t);
}

/// Whether [at] is the same India calendar day as [now].
bool isTodayIst(DateTime at, {DateTime? now}) {
  final t = _ist(at);
  final n = _ist(now ?? DateTime.now());
  return t.year == n.year && t.month == n.month && t.day == n.day;
}
