import 'package:intl/intl.dart';
import 'package:weathur_app/data/weather_models.dart';

/// One ray of the dial.
class HourSlot {
  const HourSlot({
    required this.reading,
    required this.clockHour,
    required this.dayOffset,
    required this.dayLabel,
    this.isPast = false,
  });

  final Reading reading;

  /// 0 to 23, in the city's own time.
  final int clockHour;

  /// Days from the city's today.
  final int dayOffset;
  final String dayLabel;
  final bool isPast;
}

class HourWindow {
  const HourWindow(this.slots, this.initialIndex);

  static const empty = HourWindow([], 0);

  final List<HourSlot> slots;
  final int initialIndex;
}

/// The current hour and up to 23 after it. Empty once the data has run out.
HourWindow nextHours(Forecast f, DateTime now) {
  final all = _allHours(f);
  final start = _currentIndex(all, now);
  if (start < 0) return HourWindow.empty;
  return HourWindow([
    for (final (i, h) in all.skip(start).take(24).indexed)
      _slot(h, today: all[start], live: i == 0 ? _live(f, now) : null),
  ], 0);
}

/// Midnight to midnight for one day, starting at noon, or at the current hour
/// for today.
HourWindow wholeDay(Forecast f, int dayIndex, DateTime now) {
  final all = _allHours(f);
  final hours = f.days[dayIndex].hours;
  final start = _currentIndex(all, now);
  if (hours.isEmpty || start < 0) return HourWindow.empty;
  final nowHour = all[start];
  final nowIndex = hours.indexOf(nowHour);
  final noon = hours.indexWhere((h) => _clockHour(h) == 12);
  return HourWindow([
    for (final (i, h) in hours.indexed)
      _slot(
        h,
        today: nowHour,
        live: i == nowIndex ? _live(f, now) : null,
        isPast: h.epoch < nowHour.epoch,
      ),
  ], nowIndex >= 0 ? nowIndex : (noon >= 0 ? noon : 0));
}

/// Days from the city's today, or null when the data has run out.
int? dayOffsetOf(Forecast f, int dayIndex, DateTime now) {
  final all = _allHours(f);
  final start = _currentIndex(all, now);
  if (start < 0) return null;
  return _daysBetween(all[start].time, f.days[dayIndex].date);
}

String dayName(Forecast f, int dayIndex, DateTime now) =>
    _dayLabel(f.days[dayIndex].date, dayOffsetOf(f, dayIndex, now));

/// `3 PM`, `Tomorrow, 8 AM` or `Thu, 3 PM`.
String slotLabel(HourSlot s) => s.dayOffset == 0
    ? hourLabel(s.clockHour)
    : '${s.dayLabel}, ${hourLabel(s.clockHour)}';

String hourLabel(int clockHour) =>
    '${clockHour % 12 == 0 ? 12 : clockHour % 12} ${clockHour < 12 ? 'AM' : 'PM'}';

List<Reading> _allHours(Forecast f) => [for (final d in f.days) ...d.hours];

// Compares epochs without rounding them: half-hour zones start at :30.
int _currentIndex(List<Reading> all, DateTime now) {
  final epoch = now.millisecondsSinceEpoch ~/ 1000;
  if (all.isEmpty || epoch >= all.last.epoch + 3600) return -1;
  return all.lastIndexWhere((h) => h.epoch <= epoch);
}

Reading? _live(Forecast f, DateTime now) {
  final age = now.millisecondsSinceEpoch ~/ 1000 - f.updatedEpoch;
  return age < 3600 ? f.current : null;
}

HourSlot _slot(Reading hour,
    {required Reading today, Reading? live, bool isPast = false}) {
  final offset = _daysBetween(today.time, hour.time);
  return HourSlot(
    reading: live ?? hour,
    clockHour: _clockHour(hour),
    dayOffset: offset,
    dayLabel: _dayLabel(hour.time, offset),
    isPast: isPast,
  );
}

// Read as UTC: as phone time, an hour skipped by the phone's clock change moves.
int _clockHour(Reading h) => DateTime.parse('${h.time}Z').hour;

int _daysBetween(String from, String to) =>
    _dateOf(to).difference(_dateOf(from)).inDays;

// UTC, so the phone's own clock changes cannot shorten a day.
DateTime _dateOf(String time) {
  final d = DateTime.parse(time);
  return DateTime.utc(d.year, d.month, d.day);
}

String _dayLabel(String time, int? offset) => switch (offset) {
      0 => 'Today',
      1 => 'Tomorrow',
      _ => DateFormat('E').format(_dateOf(time)),
    };
