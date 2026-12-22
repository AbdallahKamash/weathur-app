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

  SavedForecast? cached(String cityKey) {
    final text = _box.get(cityKey);
    if (text == null) return null;
    try {
      final json = jsonDecode(text) as Map<String, dynamic>;
      return (
        forecast: Forecast.fromJson(json['reply'] as Map<String, dynamic>),
        fetchedAt: DateTime.fromMillisecondsSinceEpoch(json['fetched'] as int),
      );
    } catch (_) {
      return null; // Damaged or from another version: fetch it again.
    }
  }

  Future<SavedForecast> refresh(String cityKey, String query) async {
    final reply = await _client.forecast(query);
    final fetchedAt = _now();
    await _box.put(
        cityKey,
        jsonEncode(
            {'fetched': fetchedAt.millisecondsSinceEpoch, 'reply': reply}));
    return (forecast: Forecast.fromJson(reply), fetchedAt: fetchedAt);
  }

  Future<List<Place>> search(String text) => _client.search(text);
}
