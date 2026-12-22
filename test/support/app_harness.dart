import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weathur_app/app.dart';
import 'package:weathur_app/data/location_source.dart';
import 'package:weathur_app/data/weather_models.dart';
import 'package:weathur_app/data/weather_repository.dart';
import 'package:weathur_app/services.dart';
import 'package:weathur_app/state/cities_controller.dart';
import 'package:weathur_app/state/settings_controller.dart';
import 'package:weathur_app/state/weather_controller.dart';

import 'fakes.dart';
import 'sample_forecast.dart';

City testCity(int id, [String? name]) => City(
    id: id,
    name: name ?? 'City $id',
    region: 'Region',
    country: 'Country',
    lat: 1,
    lon: 2);

int _boxes = 0;

class TestApp {
  TestApp._(this.services, this.service, this.location, this._time);

  final AppServices services;
  final FakeService service;
  final FakeLocation location;
  final List<DateTime> _time;

  DateTime get now => _time.first;
  set now(DateTime t) => _time[0] = t;

  /// Opens the whole app at 3:20 PM with [saved] stored for each city.
  static Future<TestApp> open(
    WidgetTester t, {
    List<City>? cities,
    Forecast? saved,
    bool hasSaved = true,
    Duration savedAge = Duration.zero,
    Future<http.Response> Function(http.Request)? onRequest,
    LocationStatus location = LocationStatus.denied,
    Size size = const Size(412, 915),
    double text = 1,
    bool still = true,
  }) async {
    t.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    t.platformDispatcher
      ..textScaleFactorTestValue = text
      ..accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: still);
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);

    final time = [DateTime.utc(2026, 12, 22, 15, 20)];
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    // Kept in memory: real files never finish inside a widget test.
    final box = await Hive.openBox<String>('app_${_boxes++}', bytes: Uint8List(0));
    final own = cities ?? [testCity(1, 'London')];
    if (hasSaved) {
      for (final c in own) {
        await box.put(
            c.key,
            jsonEncode({
              'fetched': time.first.subtract(savedAge).millisecondsSinceEpoch,
              'reply': toJson(saved ?? sampleForecast()),
            }));
      }
    }
    final service = FakeService()
      ..onRequest = onRequest ??
          (r) async => throw http.ClientException('down', r.url);
    final repo = WeatherRepository(service.client, box, now: () => time.first);
    final list = CitiesController(prefs);
    own.forEach(list.add);
    if (own.isNotEmpty) list.select(own.first.key);
    final spot = FakeLocation(location == LocationStatus.found
        ? const LocationResult.at(3, 4)
        : LocationResult.failed(location));
    final services = AppServices(
      settings: SettingsController(prefs),
      cities: list,
      repo: repo,
      location: spot,
      weather: WeatherController(
          repo: repo, cities: list, location: spot, now: () => time.first),
    );
    addTearDown(services.weather.dispose);
    await t.pumpWidget(WeathurApp(services: services));
    await t.pump(const Duration(milliseconds: 100));
    return TestApp._(services, service, spot, time);
  }
}

/// Runs a sheet or page change to its end; clouds never settle.
Future<void> settle(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(seconds: 1));
  await t.pump(const Duration(milliseconds: 100));
}

/// Value shown on the tile called [label].
Finder onTile(String label, String value) => find.descendant(
    of: find.ancestor(
        of: find.text(label), matching: find.byType(MergeSemantics)),
    matching: find.text(value));

Finder onDial(String text) => find.descendant(
    of: find.byKey(const Key('dial-face')), matching: find.text(text));

Future<void> show(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
}
