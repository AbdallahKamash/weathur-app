import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:weathur_app/data/location_source.dart';
import 'package:weathur_app/data/weather_client.dart';
import 'package:weathur_app/data/weather_models.dart';

class FakeLocation implements LocationSource {
  FakeLocation(this.result);

  LocationResult result;
  final asked = <bool>[];

  @override
  Future<LocationResult> locate({bool ask = false}) async {
    asked.add(ask);
    return result;
  }
}

/// A weather service whose replies the test controls.
class FakeService {
  final requests = <Uri>[];
  Future<http.Response> Function(http.Request)? onRequest;

  late final client = WeatherClient(MockClient((r) {
    requests.add(r.url);
    return onRequest!(r);
  }), apiKey: 'SECRET');

  static http.Response reply(Forecast f) => http.Response.bytes(
      utf8.encode(jsonEncode(toJson(f))), 200);
}

Future<Box<String>> tempBox() async {
  final dir = await Directory.systemTemp.createTemp('weathur_test');
  Hive.init(dir.path);
  return Hive.openBox<String>('forecasts_v2_${dir.path.hashCode}');
}

Map<String, dynamic> toJson(Forecast f) => {
      'location': {
        'name': f.place.name,
        'region': f.place.region,
        'country': f.place.country,
        'lat': f.place.lat,
        'lon': f.place.lon,
        'tz_id': f.place.tzId,
      },
      'current': {
        ..._reading(f.current),
        'last_updated_epoch': f.current.epoch,
        'last_updated': f.current.time,
        if (f.current.air case final a?)
          'air_quality': {
            'us-epa-index': a.epa,
            'pm2_5': a.pm25,
            'pm10': a.pm10,
            'o3': a.o3,
            'no2': a.no2,
          },
      },
      'forecast': {
        'forecastday': [
          for (final d in f.days)
            {
              'date': d.date,
              'day': {
                'mintemp_c': d.minC,
                'maxtemp_c': d.maxC,
                'totalprecip_mm': d.totalPrecipMm,
                'daily_chance_of_rain': d.rainChance,
                'condition': {'text': d.condition},
              },
              'astro': {
                'sunrise': d.astro.sunrise ?? 'No sunrise',
                'sunset': d.astro.sunset ?? 'No sunset',
                'moon_phase': d.astro.moonPhase,
              },
              'hour': [
                for (final h in d.hours)
                  {..._reading(h), 'time_epoch': h.epoch, 'time': h.time},
              ],
            },
        ],
      },
    };

Map<String, dynamic> _reading(Reading r) => {
      'temp_c': r.tempC,
      'feelslike_c': r.feelsC,
      'wind_kph': r.windKph,
      'gust_kph': r.gustKph,
      'uv': r.uv,
      'precip_mm': r.precipMm,
      'vis_km': r.visKm,
      'pressure_mb': r.pressureMb,
      'dewpoint_c': r.dewC,
      'windchill_c': r.windChillC,
      'heatindex_c': r.heatIndexC,
      'humidity': r.humidity,
      'cloud': r.cloud,
      'chance_of_rain': r.rainChance,
      'wind_degree': r.windDegree,
      'wind_dir': r.windDir,
      'condition': {'text': r.condition, 'code': r.code},
      'is_day': r.isDay ? 1 : 0,
    };
