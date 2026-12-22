import 'dart:async';
import 'dart:ui';

import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weathur_app/app.dart';
import 'package:weathur_app/config.dart';
import 'package:weathur_app/data/location_source.dart';
import 'package:weathur_app/data/weather_client.dart';
import 'package:weathur_app/data/weather_repository.dart';
import 'package:weathur_app/data/widget_sync.dart';
import 'package:weathur_app/services.dart';
import 'package:weathur_app/state/cities_controller.dart';
import 'package:weathur_app/state/settings_controller.dart';
import 'package:weathur_app/state/weather_controller.dart';

Future<void> main() async {
  assert(
    weatherApiKey.isNotEmpty,
    'WEATHER_API_KEY is missing. Run with --dart-define-from-file=config.json',
  );
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final prefs = await SharedPreferences.getInstance();
  final box = await _openForecasts();

  final repo = WeatherRepository(
      WeatherClient(http.Client(), apiKey: weatherApiKey), box,
      now: DateTime.now);
  final cities = CitiesController(prefs);
  final location = DeviceLocation();
  final settings = SettingsController(prefs,
      region: PlatformDispatcher.instance.locale.countryCode);
  final weather = WeatherController(
      repo: repo, cities: cities, location: location, now: DateTime.now);
  WidgetSync(
      cities: cities,
      settings: settings,
      weather: weather,
      repo: repo,
      apiKey: weatherApiKey);
  runApp(WeathurApp(
    services: AppServices(
      settings: settings,
      cities: cities,
      weather: weather,
      repo: repo,
      location: location,
    ),
  ));
}

Future<Box<String>> _openForecasts() async {
  const name = 'forecasts_v2';
  try {
    // Left behind by the first version of the app.
    await Hive.deleteBoxFromDisk('forecast');
  } catch (_) {}
  try {
    return await Hive.openBox<String>(name);
  } catch (_) {
    // Only a cache: start again if the file is damaged.
    await Hive.deleteBoxFromDisk(name);
    return Hive.openBox<String>(name);
  }
}
