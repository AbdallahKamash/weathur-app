double? _num(Object? v) => v is num ? v.toDouble() : null;
int? _int(Object? v) => v is num ? v.round() : null;
String _text(Object? v) => v is String ? v : '';
Map<String, dynamic> _map(Object? v) =>
    v is Map ? v.cast<String, dynamic>() : const {};

/// A weather reply. Values stay metric; units are converted when shown, and
/// anything the service leaves out is null.
class Forecast {
  const Forecast({
    required this.place,
    required this.current,
    required this.days,
    required this.updatedEpoch,
  });

  factory Forecast.fromJson(Map<String, dynamic> json) {
    final current = Reading.fromJson(_map(json['current']));
    final days = _map(json['forecast'])['forecastday'];
    return Forecast(
      place: Place.fromJson(_map(json['location'])),
      current: current,
      days: [
        if (days is List)
          for (final d in days)
            if (DateTime.tryParse(_text(_map(d)['date'])) != null)
              ForecastDay.fromJson(_map(d)),
      ],
      updatedEpoch: current.epoch,
    );
  }

  bool get hasHours => days.any((d) => d.hours.isNotEmpty);

  final Place place;
  final Reading current;
  final List<ForecastDay> days;
  final int updatedEpoch;
}

class Place {
  const Place({
    this.id,
    required this.name,
    required this.region,
    required this.country,
    required this.lat,
    required this.lon,
    this.tzId = '',
  });

  factory Place.fromJson(Map<String, dynamic> json) => Place(
        id: _int(json['id']),
        name: _text(json['name']),
        region: _text(json['region']),
        country: _text(json['country']),
        lat: _num(json['lat']) ?? 0,
        lon: _num(json['lon']) ?? 0,
        tzId: _text(json['tz_id']),
      );

  final int? id;
  final String name, region, country, tzId;
  final double lat, lon;
}

class Reading {
  const Reading({
    required this.epoch,
    required this.time,
    this.tempC,
    this.feelsC,
    this.windKph,
    this.gustKph,
    this.uv,
    this.precipMm,
    this.visKm,
    this.pressureMb,
    this.dewC,
    this.windChillC,
    this.heatIndexC,
    this.humidity,
    this.cloud,
    this.rainChance,
    this.windDegree,
    this.windDir = '',
    this.condition = '',
    this.code = 1000,
    this.isDay = true,
    this.air,
  });

  /// Reads both the live reading and an hour of the forecast.
  factory Reading.fromJson(Map<String, dynamic> json) {
    final condition = _map(json['condition']);
    return Reading(
      epoch: _int(json['time_epoch'] ?? json['last_updated_epoch']) ?? 0,
      time: _text(json['time'] ?? json['last_updated']),
      tempC: _num(json['temp_c']),
      feelsC: _num(json['feelslike_c']),
      windKph: _num(json['wind_kph']),
      gustKph: _num(json['gust_kph']),
      uv: _num(json['uv']),
      precipMm: _num(json['precip_mm']),
      visKm: _num(json['vis_km']),
      pressureMb: _num(json['pressure_mb']),
      dewC: _num(json['dewpoint_c']),
      windChillC: _num(json['windchill_c']),
      heatIndexC: _num(json['heatindex_c']),
      humidity: _int(json['humidity']),
      cloud: _int(json['cloud']),
      rainChance: _int(json['chance_of_rain']),
      windDegree: _int(json['wind_degree']),
      windDir: _text(json['wind_dir']),
      condition: _text(condition['text']).trim(),
      code: _int(condition['code']) ?? 1000,
      isDay: json['is_day'] != 0,
      air: AirQuality.fromJson(json['air_quality']),
    );
  }

  final int epoch;

  /// Local time in the city, as `2026-12-22 14:00`.
  final String time;
  final double? tempC, feelsC, windKph, gustKph, uv, precipMm, visKm;
  final double? pressureMb, dewC, windChillC, heatIndexC;
  final int? humidity, cloud, rainChance, windDegree;
  final String windDir, condition;
  final int code;
  final bool isDay;
  final AirQuality? air;
}

class AirQuality {
  const AirQuality({this.epa, this.pm25, this.pm10, this.o3, this.no2});

  static AirQuality? fromJson(Object? value) {
    final json = _map(value);
    if (json.isEmpty) return null;
    return AirQuality(
      epa: _int(json['us-epa-index']),
      pm25: _num(json['pm2_5']),
      pm10: _num(json['pm10']),
      o3: _num(json['o3']),
      no2: _num(json['no2']),
    );
  }

  final int? epa;
  final double? pm25, pm10, o3, no2;
}

class ForecastDay {
  const ForecastDay({
    required this.date,
    this.minC,
    this.maxC,
    this.totalPrecipMm,
    this.rainChance,
    this.condition = '',
    this.astro = const Astro(),
    this.hours = const [],
  });

  factory ForecastDay.fromJson(Map<String, dynamic> json) {
    final day = _map(json['day']);
    final hours = json['hour'];
    return ForecastDay(
      date: _text(json['date']),
      minC: _num(day['mintemp_c']),
      maxC: _num(day['maxtemp_c']),
      totalPrecipMm: _num(day['totalprecip_mm']),
      rainChance: _int(day['daily_chance_of_rain']),
      condition: _text(_map(day['condition'])['text']).trim(),
      astro: Astro.fromJson(_map(json['astro'])),
      hours: [
        if (hours is List)
          for (final h in hours)
            if (_isHour(h)) Reading.fromJson(_map(h)),
      ],
    );
  }

  static final _time = RegExp(r'^\d{4}-\d\d-\d\d \d\d:\d\d$');

  static bool _isHour(Object? h) {
    final json = _map(h);
    return json['time_epoch'] is num && _time.hasMatch(_text(json['time']));
  }

  /// Date in the city, as `2026-12-22`.
  final String date;
  final double? minC, maxC, totalPrecipMm;
  final int? rainChance;
  final String condition;
  final Astro astro;
  final List<Reading> hours;
}

class Astro {
  const Astro({this.sunrise, this.sunset, this.moonPhase});

  factory Astro.fromJson(Map<String, dynamic> json) => Astro(
        sunrise: _clock(json['sunrise']),
        sunset: _clock(json['sunset']),
        moonPhase: _text(json['moon_phase']).isEmpty
            ? null
            : _text(json['moon_phase']),
      );

  /// Polar places answer "No sunrise" where a time is expected.
  static String? _clock(Object? v) =>
      v is String && RegExp(r'^\d{1,2}:\d{2} [AP]M$').hasMatch(v) ? v : null;

  final String? sunrise, sunset, moonPhase;
}
