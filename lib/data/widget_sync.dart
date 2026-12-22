import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:weathur_app/data/weather_repository.dart';
import 'package:weathur_app/state/cities_controller.dart';
import 'package:weathur_app/state/settings_controller.dart';
import 'package:weathur_app/state/weather_controller.dart';

/// Hands the home screen widgets what they need to draw, and to download the
/// forecast themselves while the app is closed.
class WidgetSync {
  WidgetSync({
    required this.cities,
    required this.settings,
    required this.weather,
    required this.repo,
    required this.apiKey,
    Future<void> Function(String data)? send,
  }) : _send = send ?? _toPhone {
    _changes.addListener(_update);
    _update();
  }

  static const _channel = MethodChannel('weathur/widgets');

  final CitiesController cities;
  final SettingsController settings;
  final WeatherController weather;
  final WeatherRepository repo;
  final String apiKey;
  final Future<void> Function(String data) _send;

  late final _changes = Listenable.merge([cities, settings, weather]);
  Object? _last;

  void dispose() => _changes.removeListener(_update);

  // The weather also notifies for every dragged hour, which widgets don't show.
  void _update() {
    final city = cities.active, units = settings.units;
    final state = (
      city?.key,
      city?.query,
      city?.name,
      units,
      settings.theme,
      weather.updatedAt,
    );
    if (state == _last) return;
    _last = state;
    unawaited(_send(jsonEncode({
      'version': 1,
      'city': city == null
          ? null
          : {'key': city.key, 'query': city.query, 'name': city.name},
      'fahrenheit': units.fahrenheit,
      'miles': units.miles,
      'theme': settings.theme.name,
      'apiKey': apiKey,
      // As stored: {"fetched": ms, "reply": the service's own reply}.
      'saved': city == null ? null : repo.savedText(city.key),
    })));
  }

  static Future<void> _toPhone(String data) async {
    try {
      await _channel.invokeMethod<void>('save', data);
    } on MissingPluginException {
      // No widgets on this platform.
    } on PlatformException {
      // The app works without them, and the next change tries again.
    }
  }
}
