import 'package:weathur_app/data/weather_models.dart';

/// Builds a forecast whose hours start at local midnight of [firstDay] in a
/// city [offset] ahead of UTC.
Forecast sampleForecast({
  DateTime? firstDay,
  Duration offset = Duration.zero,
  int days = 3,
  DateTime? updated,
  String name = 'Testville',
  AirQuality? air = const AirQuality(epa: 1, pm25: 3, pm10: 9, o3: 60, no2: 12),
  Astro astro = const Astro(
      sunrise: '07:00 AM', sunset: '05:30 PM', moonPhase: 'Full Moon'),
  double liveTemp = 99,
  double rainMm = 0,
}) {
  final day0 = firstDay ?? DateTime.utc(2026, 12, 22);
  String two(int n) => n.toString().padLeft(2, '0');
  String date(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';
  int epoch(DateTime local) =>
      local.subtract(offset).millisecondsSinceEpoch ~/ 1000;
  final out = <ForecastDay>[];
  for (var d = 0; d < days; d++) {
    final day = day0.add(Duration(days: d));
    out.add(ForecastDay(
      date: date(day),
      minC: 8.0 + d,
      maxC: 18.0 + d,
      totalPrecipMm: 1.2,
      rainChance: 40,
      condition: 'Sunny',
      astro: astro,
      hours: [
        for (var h = 0; h < 24; h++)
          Reading(
            epoch: epoch(day.add(Duration(hours: h))),
            time: '${date(day)} ${two(h)}:00',
            tempC: 8.0 + (h <= 12 ? h : 24 - h) * 0.8 + d,
            feelsC: 7.0 + (h <= 12 ? h : 24 - h) * 0.8 + d,
            windKph: 10.0 + h,
            gustKph: 20.0 + h,
            uv: h > 7 && h < 17 ? 3 : 0,
            precipMm: rainMm,
            visKm: 10,
            pressureMb: 1012,
            dewC: 4,
            windChillC: 6,
            heatIndexC: 15,
            humidity: 50 + h,
            cloud: h * 4,
            rainChance: h,
            windDegree: 300,
            windDir: 'WNW',
            condition: h > 6 && h < 18 ? 'Sunny' : 'Clear',
            isDay: h > 6 && h < 18,
          ),
      ],
    ));
  }
  final at = updated ?? day0.add(const Duration(hours: 15)).subtract(offset);
  final live = at.millisecondsSinceEpoch ~/ 1000;
  return Forecast(
    place: Place(
        name: name, region: 'Region', country: 'Country', lat: 1, lon: 2),
    current: Reading(
        epoch: live,
        time: 'live',
        tempC: liveTemp,
        feelsC: 14,
        windKph: 12,
        uv: 2,
        humidity: 56,
        cloud: 25,
        rainChance: 10,
        windDegree: 316,
        windDir: 'NW',
        condition: 'Sunny',
        air: air),
    days: out,
    updatedEpoch: live,
  );
}
