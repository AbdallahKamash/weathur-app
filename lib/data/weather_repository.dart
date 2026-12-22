import 'dart:convert';

import 'package:hive/hive.dart';
import 'package:weathur_app/data/weather_client.dart';
import 'package:weathur_app/data/weather_models.dart';

typedef SavedForecast = ({Forecast forecast, DateTime fetchedAt});

/// Fetches forecasts and keeps the last one for each city.
class WeatherRepository {
  WeatherRepository(this._client, this._box, {required DateTime Function() now})
      : _now = now;

  final WeatherClient _client;
  final Box<String> _box;
  final DateTime Function() _now;

  /// The last forecast as it was stored.
  String? savedText(String cityKey) => _box.get(cityKey);

  SavedForecast? cached(String cityKey) {
    final text = _box.get(cityKey);
    if (text == null) return null;
    try {
      final json = jsonDecode(text) as Map<String, dynamic>;
      final forecast = Forecast.fromJson(json['reply'] as Map<String, dynamic>);
      if (!forecast.hasHours) return null;
      return (
        forecast: forecast,
        fetchedAt: DateTime.fromMillisecondsSinceEpoch(json['fetched'] as int),
      );
    } catch (_) {
      return null; // Damaged or from another version: fetch it again.
    }
  }

  Future<SavedForecast> refresh(String cityKey, String query) async {
    final reply = await _client.forecast(query);
    final forecast = Forecast.fromJson(reply);
    // Checked before saving, so a broken reply can't replace a good forecast.
    if (!forecast.hasHours) throw const WeatherException(WeatherFailure.server);
    final fetchedAt = _now();
    try {
      await _box.put(
          cityKey,
          jsonEncode(
              {'fetched': fetchedAt.millisecondsSinceEpoch, 'reply': reply}));
    } catch (_) {
      // Storage may be full. The forecast can still be shown.
    }
    return (forecast: forecast, fetchedAt: fetchedAt);
  }

  Future<List<Place>> search(String text) => _client.search(text);
}
