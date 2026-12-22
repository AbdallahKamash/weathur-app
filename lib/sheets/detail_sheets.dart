import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/data/weather_models.dart';
import 'package:weathur_app/logic/hour_window.dart';
import 'package:weathur_app/services.dart';
import 'package:weathur_app/theme/app_theme.dart';
import 'package:weathur_app/widgets/hour_bars.dart';
import 'package:weathur_app/widgets/tiles.dart';

enum DetailKind { feels, rain, wind, uv, humidity, air, sun }

Future<void> showDetailSheet(BuildContext context, DetailKind kind) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _DetailSheet(kind),
    );

String percent(num? v) => v == null ? '-' : '${v.round()}%';
String plain(num? v) => v == null ? '-' : '${v.round()}';

/// `07:41 AM` as `7:41 AM`.
String clockText(String? v) =>
    v == null ? '-' : v.replaceFirst(RegExp('^0'), '');

String airWord(int? epa) => switch (epa) {
      1 => 'Good',
      2 => 'Moderate',
      3 => 'Unhealthy for some',
      4 => 'Unhealthy',
      5 => 'Very unhealthy',
      6 => 'Hazardous',
      _ => '-',
    };

(String, String) uvAdvice(double? uv) => switch (uv?.round()) {
      null => ('-', 'There is no UV reading for this hour.'),
      < 3 => ('Low', 'You can be outside without protection.'),
      < 6 => ('Moderate', 'Wear sunscreen, and find shade around noon.'),
      < 8 => ('High', 'Wear sunscreen, a hat and sunglasses.'),
      < 11 => ('Very high', 'Cover up and stay in the shade around noon.'),
      _ => ('Extreme', 'Avoid the sun around noon. Skin can burn in minutes.'),
    };

String dayLength(Astro? a) {
  int? minutes(String? v) {
    final m = RegExp(r'^(\d+):(\d+) (AM|PM)$').firstMatch(v ?? '');
    if (m == null) return null;
    return int.parse(m[1]!) % 12 * 60 +
        int.parse(m[2]!) +
        (m[3] == 'PM' ? 720 : 0);
  }

  final rise = minutes(a?.sunrise), set = minutes(a?.sunset);
  if (rise == null || set == null) return '-';
  final length = (set - rise + 1440) % 1440;
  return '${length ~/ 60} h ${length % 60} min';
}

class _DetailSheet extends StatelessWidget {
  const _DetailSheet(this.kind);

  final DetailKind kind;

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final weather = services.weather, units = services.settings.units;
    return ListenableBuilder(
      listenable: weather,
      builder: (context, _) {
        final slot = weather.slot;
        if (slot == null) return const SizedBox(height: 120);
        final r = slot.reading, day = weather.day, air = weather.air;
        final when = slotLabel(slot);

        Widget chart(String title, double? Function(Reading) pick,
                String Function(double?) format,
                {double? top}) =>
            HourBars(
              title: title,
              slots: weather.window.slots,
              values: [for (final s in weather.window.slots) pick(s.reading)],
              selected: weather.selected,
              format: format,
              top: top,
              onSelect: weather.selectHour,
            );

        return switch (kind) {
          DetailKind.feels => _Layout(
              title: 'Feels like',
              when: when,
              value: units.temp(r.feelsC),
              facts: {
                'Actual temperature': units.temp(r.tempC),
                'Humidity': percent(r.humidity),
                if ((r.tempC ?? 0) < 20)
                  'Wind chill': units.temp(r.windChillC)
                else
                  'Heat index': units.temp(r.heatIndexC),
              },
            ),
          DetailKind.rain => _Layout(
              title: 'Rain',
              when: when,
              value: percent(r.rainChance),
              chart: chart(
                  'Chance by hour', (r) => r.rainChance?.toDouble(), percent,
                  top: 100),
              facts: {
                'Expected this hour': units.rain(r.precipMm),
                slot.dayOffset == 0
                        ? 'Total today'
                        : slot.dayOffset == 1
                            ? 'Total tomorrow'
                            : 'Total ${slot.dayLabel}':
                    units.rain(day?.totalPrecipMm),
              },
            ),
          DetailKind.wind => _Layout(
              title: 'Wind',
              when: when,
              value: units.speed(r.windKph),
              glyph: WindArrow(fromDegree: r.windDegree, size: 34),
              chart: chart('Speed by hour', (r) => r.windKph, units.speed),
              facts: {
                'Gusts': units.speed(r.gustKph),
                'Coming from': r.windDir.isEmpty ? '-' : r.windDir,
              },
            ),
          DetailKind.uv => _Layout(
              title: 'UV',
              when: when,
              value: '${plain(r.uv)}, ${uvAdvice(r.uv).$1}'
                  .replaceFirst('-, -', '-'),
              note: uvAdvice(r.uv).$2,
              chart: chart('UV by hour', (r) => r.uv, plain, top: 11),
            ),
          DetailKind.humidity => _Layout(
              title: 'Humidity',
              when: when,
              value: percent(r.humidity),
              note: 'The closer the dew point is to the temperature, '
                  'the more humid it feels.',
              facts: {
                'Dew point': units.temp(r.dewC),
                'Temperature': units.temp(r.tempC),
              },
            ),
          DetailKind.air => _Layout(
              title: 'Air quality',
              when: 'Now',
              value: airWord(air?.epa),
              facts: {
                'Fine particles, PM2.5': _micrograms(air?.pm25),
                'Coarse particles, PM10': _micrograms(air?.pm10),
                'Ozone': _micrograms(air?.o3),
                'Nitrogen dioxide': _micrograms(air?.no2),
              },
            ),
          DetailKind.sun => _Layout(
              title: 'Sunrise and sunset',
              when: slot.dayLabel,
              value: '${dayLength(day?.astro)} of daylight'
                  .replaceFirst('- of daylight', '-'),
              facts: {
                'Sunrise': clockText(day?.astro.sunrise),
                'Sunset': clockText(day?.astro.sunset),
                'Moon': day?.astro.moonPhase ?? '-',
              },
            ),
        };
      },
    );
  }

  static String _micrograms(double? v) =>
      v == null ? '-' : '${v.toStringAsFixed(v < 10 ? 1 : 0)} µg/m³';
}

class _Layout extends StatelessWidget {
  const _Layout({
    required this.title,
    required this.when,
    required this.value,
    this.glyph,
    this.note,
    this.chart,
    this.facts = const {},
  });

  final String title, when, value;
  final Widget? glyph, chart;
  final String? note;
  final Map<String, String> facts;

  @override
  Widget build(BuildContext context) {
    final c = Shades.of(context), text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(Space.xl, 0, Space.xl,
          Space.xxl + MediaQuery.viewPaddingOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(title, style: text.titleLarge)),
          const SizedBox(height: Space.l),
          Row(children: [
            Expanded(
              child: Text(value,
                  style: text.displayLarge!
                      .copyWith(fontSize: value.length > 9 ? 30 : 44)),
            ),
            if (glyph != null) SizedBox.square(dimension: 52, child: glyph),
          ]),
          const SizedBox(height: Space.xs),
          Text(when, style: text.bodyLarge!.copyWith(color: c.mid)),
          if (note != null) ...[
            const SizedBox(height: Space.m),
            Text(note!, style: text.bodyLarge),
          ],
          if (chart != null) ...[const SizedBox(height: Space.xl), chart!],
          if (facts.isNotEmpty) const SizedBox(height: Space.l),
          for (final MapEntry(:key, value: fact) in facts.entries)
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.s),
                child: Row(children: [
                  Expanded(flex: 3, child: Text(key, style: text.bodyLarge)),
                  const SizedBox(width: Space.m),
                  Expanded(
                      flex: 2,
                      child: Text(fact,
                          textAlign: TextAlign.end, style: text.titleMedium)),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}
