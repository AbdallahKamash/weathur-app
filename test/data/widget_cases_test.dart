import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:weathur_app/data/weather_models.dart';
import 'package:weathur_app/logic/dial_geometry.dart';
import 'package:weathur_app/logic/hour_window.dart';
import 'package:weathur_app/logic/units.dart';
import 'package:weathur_app/screens/home_page.dart';
import 'package:weathur_app/widgets/sky.dart';

import '../support/fakes.dart';
import '../support/sample_forecast.dart';

/// What the app shows at a moment. The Kotlin and Swift widgets are tested
/// against the same file, so all three stay in step.
///
/// To rewrite it after a deliberate change: `WRITE_CASES=1 flutter test
/// test/data/widget_cases_test.dart`.
void main() {
  final file = File('test/fixtures/widget_cases.json');

  test('widget cases match the app', () {
    final london = _slim(
        jsonDecode(File('test/fixtures/forecast.json').readAsStringSync())
            as Map<String, dynamic>);
    final delhi = _slim(toJson(sampleForecast(
        name: 'Delhi', offset: const Duration(hours: 5, minutes: 30))));
    final replies = {'london': london, 'delhi': delhi, 'gaps': _withGaps(london), 'wet': _wet(london)};
    final cases = [
      for (final (name, reply, now, fetched, fahrenheit) in [
        ('live reading', 'london', '2026-12-22T05:22', '2026-12-22T05:22', false),
        ('live reading too old', 'london', '2026-12-22T07:40', '2026-12-22T05:22', false),
        ('old forecast, fahrenheit', 'london', '2026-12-22T17:05', '2026-12-22T05:22', true),
        ('last hours', 'london', '2026-12-24T20:10', '2026-12-24T19:50', false),
        ('run out', 'london', '2026-12-25T00:00', '2026-12-22T05:22', false),
        ('half-hour zone', 'delhi', '2026-12-22T18:40', '2026-12-22T18:40', false),
        ('rain later', 'wet', '2026-12-22T13:10', '2026-12-22T13:10', false),
        ('rain now', 'wet', '2026-12-22T17:30', '2026-12-22T17:30', false),
        ('snow later', 'wet', '2026-12-22T19:00', '2026-12-22T19:00', false),
        ('gaps and frost', 'gaps', '2026-12-22T09:00', '2026-12-22T09:00', false),
      ])
        _case(name, reply, replies[reply]!, DateTime.parse('${now}Z'),
            DateTime.parse('${fetched}Z'), fahrenheit),
    ];
    final made = '${jsonEncode({'replies': replies, 'cases': cases})}\n';
    if (Platform.environment['WRITE_CASES'] != null) {
      file.writeAsStringSync(made);
    }
    expect(jsonDecode(made), jsonDecode(file.readAsStringSync()));
  });
}

double _round(double v) => (v * 1000).round() / 1000;

Map<String, dynamic> _case(String name, String replyName,
    Map<String, dynamic> reply, DateTime now, DateTime fetched, bool f) {
  final forecast = Forecast.fromJson(reply), units = Units(fahrenheit: f);
  final slots = nextHours(forecast, now).slots;
  final rays = rayLengths([for (final s in slots) s.reading.tempC]);
  final shown = [
    for (var i = 0; i < forecast.days.length; i++)
      if ((dayOffsetOf(forecast, i, now) ?? -1) >= 0) i,
  ];
  final lows = [for (final i in shown) forecast.days[i].minC].nonNulls;
  final highs = [for (final i in shown) forecast.days[i].maxC].nonNulls;
  final low = lows.isEmpty ? 0.0 : lows.reduce(min);
  final spread = highs.isEmpty ? 1.0 : max(highs.reduce(max) - low, 1.0);
  return {
    'name': name,
    'reply': replyName,
    'now': now.millisecondsSinceEpoch,
    'fetched': fetched.millisecondsSinceEpoch,
    'fahrenheit': f,
    'hours': [
      for (final (i, s) in slots.indexed)
        {
          'hour': hourLabel(s.clockHour),
          'temp': units.temp(s.reading.tempC),
          'day': s.reading.isDay,
          'ray': rays[i] == null ? null : _round(rays[i]!),
        },
    ],
    'condition': slots.isEmpty ? '' : slots.first.reading.condition,
    'note': _note(slots, units, now.difference(fetched)),
    'days': [
      for (final i in shown)
        {
          'name': dayName(forecast, i, now),
          'low': units.temp(forecast.days[i].minC),
          'high': units.temp(forecast.days[i].maxC),
          'from': _round(((forecast.days[i].minC ?? low) - low) / spread),
          'to': _round(((forecast.days[i].maxC ?? low) - low) / spread),
        },
    ],
  };
}

/// The widgets' one useful line.
String _note(List<HourSlot> slots, Units units, Duration age) {
  if (slots.isEmpty) return '';
  if (age.inHours >= 3) return 'Updated ${agoText(age)}';
  final next = slots.take(12).toList();
  final now = fallingFor(next.first.reading.code);
  String word(Falling f) => f == Falling.rain ? 'Rain' : 'Snow';
  for (final s in next.skip(1)) {
    final then = fallingFor(s.reading.code);
    if (then == now) continue;
    return now == Falling.nothing
        ? '${word(then)} at ${hourLabel(s.clockHour)}'
        : '${word(now)} until ${hourLabel(s.clockHour)}';
  }
  final feels = next.first.reading.feelsC;
  return feels == null ? '' : 'Feels like ${units.temp(feels)}';
}

/// Only what the widgets read.
Map<String, dynamic> _slim(Map<String, dynamic> reply) {
  Map<String, dynamic> pick(Object? from, List<String> keys) =>
      {for (final k in keys) k: (from as Map)[k]};
  const reading = [
    'temp_c', 'feelslike_c', 'is_day', 'condition', 'cloud', 'wind_kph', //
  ];
  return {
    'location': pick(reply['location'], ['name']),
    'current': pick(reply['current'], ['last_updated_epoch', ...reading]),
    'forecast': {
      'forecastday': [
        for (final d in (reply['forecast'] as Map)['forecastday'] as List)
          {
            'date': (d as Map)['date'],
            'day': pick(d['day'], ['mintemp_c', 'maxtemp_c']),
            'hour': [
              for (final h in d['hour'] as List)
                pick(h, ['time_epoch', 'time', ...reading]),
            ],
          },
      ],
    },
  };
}

/// Rain from 4 PM to 7 PM, and snow from 10 PM to midnight.
Map<String, dynamic> _wet(Map<String, dynamic> from) {
  final reply = jsonDecode(jsonEncode(from)) as Map<String, dynamic>;
  final day = ((reply['forecast'] as Map)['forecastday'] as List).first as Map;
  for (final (h, hour) in (day['hour'] as List).indexed) {
    ((hour as Map)['condition'] as Map)['code'] =
        h >= 16 && h < 19 ? 1183 : (h >= 22 ? 1213 : 1000);
  }
  return reply;
}

/// A frosty day with holes in it, and hours that aren't hours.
Map<String, dynamic> _withGaps(Map<String, dynamic> from) {
  final reply = jsonDecode(jsonEncode(from)) as Map<String, dynamic>;
  final days = (reply['forecast'] as Map)['forecastday'] as List;
  final hours = (days.first as Map)['hour'] as List;
  (hours[9] as Map)['temp_c'] = -2.5;
  (hours[10] as Map)['temp_c'] = -0.4;
  (hours[11] as Map).remove('temp_c');
  (hours[12] as Map).remove('condition');
  hours[13] = {'time': 'soon'};
  (hours[9] as Map).remove('feelslike_c');
  for (final d in days) {
    for (final h in (d as Map)['hour'] as List) {
      final c = (h as Map)['condition'];
      if (c is Map) c['code'] = 1000;
    }
  }
  ((days[1] as Map)['day'] as Map).remove('mintemp_c');
  return reply;
}
