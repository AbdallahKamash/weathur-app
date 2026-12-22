import 'package:flutter_test/flutter_test.dart';
import 'package:weathur_app/logic/hour_window.dart';

import '../support/sample_forecast.dart';

void main() {
  final at1520 = DateTime.utc(2026, 12, 22, 15, 20);

  test('starts at the current hour and crosses midnight', () {
    final w = nextHours(sampleForecast(), at1520);
    expect(w.slots, hasLength(24));
    expect(w.initialIndex, 0);
    expect(slotLabel(w.slots.first), '3 PM');
    expect(w.slots[8].dayOffset, 0);
    expect(w.slots[9].dayOffset, 1);
    expect(slotLabel(w.slots[17]), 'Tomorrow, 8 AM');
    expect(slotLabel(w.slots[9]), 'Tomorrow, 12 AM');
  });

  test('half-hour zone still picks the current hour', () {
    const india = Duration(hours: 5, minutes: 30);
    final f = sampleForecast(offset: india);
    // 15:20 in India is 09:50 UTC.
    final w = nextHours(f, DateTime.utc(2026, 12, 22, 9, 50));
    expect(slotLabel(w.slots.first), '3 PM');
  });

  test("uses the city's date when the phone is on another one", () {
    const auckland = Duration(hours: 13);
    final f = sampleForecast(firstDay: DateTime.utc(2026, 12, 23), offset: auckland);
    // 22 Dec 13:10 UTC is 23 Dec 02:10 in Auckland.
    final w = nextHours(f, DateTime.utc(2026, 12, 22, 13, 10));
    expect(slotLabel(w.slots.first), '2 AM');
    expect(w.slots.first.dayOffset, 0);
  });

  test('live reading is used while under an hour old, then the forecast', () {
    final f = sampleForecast(updated: DateTime.utc(2026, 12, 22, 15));
    expect(nextHours(f, at1520).slots.first.reading.tempC, 99);
    final later = nextHours(f, DateTime.utc(2026, 12, 22, 16, 5));
    expect(slotLabel(later.slots.first), '4 PM');
    expect(later.slots.first.reading.tempC, isNot(99));
  });

  test('old data keeps only the hours that remain', () {
    final w = nextHours(sampleForecast(), DateTime.utc(2026, 12, 24, 20, 30));
    expect(w.slots, hasLength(4));
    expect(slotLabel(w.slots.first), '8 PM');
  });

  test('spent or future data gives no hours', () {
    expect(nextHours(sampleForecast(), DateTime.utc(2026, 12, 25)).slots, isEmpty);
    expect(nextHours(sampleForecast(), DateTime.utc(2026, 12, 21)).slots, isEmpty);
    expect(nextHours(sampleForecast(days: 0), at1520).slots, isEmpty);
  });

  test('another day runs midnight to midnight with noon selected', () {
    final w = wholeDay(sampleForecast(), 2, at1520);
    expect(w.slots, hasLength(24));
    expect(w.slots[w.initialIndex].clockHour, 12);
    expect(slotLabel(w.slots[15]), 'Thu, 3 PM');
    expect(w.slots.any((s) => s.isPast), isFalse);
  });

  test('today selects the current hour and marks earlier ones past', () {
    final w = wholeDay(sampleForecast(), 0, at1520);
    expect(w.initialIndex, 15);
    expect(w.slots.where((s) => s.isPast), hasLength(15));
    expect(slotLabel(w.slots[15]), '3 PM');
    expect(w.slots[15].reading.tempC, 99);
  });

  test('names days from the date', () {
    final f = sampleForecast();
    expect([for (var i = 0; i < 3; i++) dayName(f, i, at1520)],
        ['Today', 'Tomorrow', 'Thu']);
  });

  // Only bites when the phone's own clocks change, so also run this file with
  // TZ=Europe/London and TZ=Africa/Cairo.
  test("the phone's clock change does not move the city's hours", () {
    for (final day in [DateTime.utc(2027, 3, 28), DateTime.utc(2027, 4, 30)]) {
      final f = sampleForecast(firstDay: day);
      final w = wholeDay(f, 0, day.add(const Duration(hours: 5)));
      expect(w.slots.map((s) => s.clockHour), List.generate(24, (i) => i));
    }
  });
}
