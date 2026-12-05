import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/core/api_enums.dart';
import 'package:irondost_customer/core/slots.dart';
import 'package:irondost_customer/data/api_client.dart';

import '../helpers.dart';

void main() {
  test('names the windows the way customers say them', () {
    expect(slotName(TimeSlot.morning), 'Morning');
    expect(slotName(TimeSlot.noon), 'Afternoon');
    expect(slotName(TimeSlot.evening), 'Evening');
  });

  test('writes hours on India time, dropping the AM/PM that repeats', () {
    expect(slotWindow(testSlot(testToday, TimeSlot.morning)), '7 – 11 AM');
    expect(slotWindow(testSlot(testToday, TimeSlot.noon)), '11 AM – 4 PM');
    expect(slotWindow(testSlot(testToday, TimeSlot.evening)), '4 – 8 PM');
  });

  test('keepWindowTogether stops a window breaking across lines, and leaves everything else alone', () {
    expect(keepWindowTogether('Arriving today, 4 – 8 PM'), 'Arriving today, 4\u00A0\u2060–\u2060\u00A08\u00A0PM');
    expect(keepWindowTogether('Back by Sat 3 Oct, 11 AM – 4 PM'), 'Back by Sat 3 Oct, 11\u00A0AM\u00A0\u2060–\u2060\u00A04\u00A0PM');
    expect(keepWindowTogether('Step 3 of 5'), 'Step 3 of 5', reason: 'no hours, no change');
    expect(keepWindowTogether('Sun 4 Oct'), 'Sun 4 Oct', reason: 'dates keep their ordinary spaces');
  });

  test('keeps half hours, and midnight and noon read as 12', () {
    SlotOptionDto at(int h, int m, int endH, int endM) => SlotOptionDto(
          date: testToday,
          slot: TimeSlot.morning,
          label: '',
          startsAt: DateTime.utc(2026, 10, 3, h, m).subtract(const Duration(hours: 5, minutes: 30)),
          endsAt: DateTime.utc(2026, 10, 3, endH, endM).subtract(const Duration(hours: 5, minutes: 30)),
          available: true,
          reason: noSlotUnavailableReason,
        );
    expect(slotWindow(at(7, 30, 11, 0)), '7:30 – 11 AM');
    expect(slotWindow(at(11, 0, 12, 30)), '11 AM – 12:30 PM');
    expect(slotWindow(at(12, 0, 14, 0)), '12 – 2 PM');
  });

  test('formats dates as the API sends them, with no time-zone drift', () {
    expect(dayChipTop('2026-10-03', today: '2026-10-03'), 'Today');
    expect(dayChipTop('2026-10-04', today: '2026-10-03'), 'Sun');
    expect(dayChipNumber('2026-10-04'), '4');
    expect(dayLong('2026-10-05', today: '2026-10-03'), 'Mon 5 Oct');
    expect(slotSummary(testSlot('2026-10-04', TimeSlot.evening), today: testToday), 'Sun 4 Oct, 4 – 8 PM');
    expect(slotSummary(testSlot(testToday, TimeSlot.evening), today: testToday), 'Today, 4 – 8 PM');
  });

  test('reads an order\'s own window label the same way', () {
    expect(windowFromLabel('16:00–20:00'), '4 – 8 PM');
    expect(windowFromLabel('07:00-11:00'), '7 – 11 AM');
    expect(windowFromLabel('11:00–16:00'), '11 AM – 4 PM');
    expect(windowFromLabel('whenever'), 'whenever');
  });

  test('writes instants on India time whatever the phone\'s zone', () {
    final nineTwelve = DateTime.utc(2026, 10, 1, 3, 42); // 9:12 AM IST
    expect(istDayLabel(nineTwelve), 'Thu 1 Oct');
    expect(istDateTimeLabel(nineTwelve), 'Thu 1 Oct, 9:12 AM');
    expect(istDateTimeLabel(DateTime.utc(2026, 10, 1, 12, 0)), 'Thu 1 Oct, 5:30 PM');
    expect(istDateTimeLabel(DateTime.utc(2026, 10, 1, 18, 35)), 'Fri 2 Oct, 12:05 AM', reason: 'past midnight in India is the next day');
  });
}
