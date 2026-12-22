import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:weathur_app/data/weather_models.dart';

enum WeatherFailure { offline, badKey, rateLimited, notFound, server }

/// Deliberately carries no cause: HTTP errors can include the request address,
/// which contains the API key.
class WeatherException implements Exception {
  const WeatherException(this.failure);

  final WeatherFailure failure;

  @override
  String toString() => 'WeatherException: ${failure.name}';
}

String placeQuery({int? id, required double lat, required double lon}) =>
    id != null ? 'id:$id' : '$lat,$lon';

class WeatherClient {
  WeatherClient(this._http, {required String apiKey}) : _apiKey = apiKey;

  static const _timeout = Duration(seconds: 15);

  final http.Client _http;
  final String _apiKey;

  Future<Map<String, dynamic>> forecast(String query) async {
    final json = await _get('forecast', {
      'q': query,
      'days': '5',
      'aqi': 'yes',
      'alerts': 'no',
    });
    if (json is! Map<String, dynamic>) {
      throw const WeatherException(WeatherFailure.server);
    }
    return json;
  }

  Future<List<Place>> search(String text) async {
    final json = await _get('search', {'q': text});
    if (json is! List) throw const WeatherException(WeatherFailure.server);
    return [
      for (final p in json)
        if (p is Map<String, dynamic>) Place.fromJson(p),
    ];
  }

  Future<Object?> _get(String path, Map<String, String> query) async {
    final uri = Uri.https(
        'api.weatherapi.com', '/v1/$path.json', {'key': _apiKey, ...query});
    final http.Response reply;
    try {
      reply = await _http.get(uri).timeout(_timeout);
    } catch (_) {
      throw const WeatherException(WeatherFailure.offline);
    }
    Object? json;
    try {
      json = jsonDecode(utf8.decode(reply.bodyBytes));
    } on FormatException {
      throw const WeatherException(WeatherFailure.server);
    }
    if (reply.statusCode == 200) return json;
    throw WeatherException(_failureFor(reply.statusCode, json));
  }

  static WeatherFailure _failureFor(int status, Object? json) {
    final error = json is Map ? json['error'] : null;
    final code = error is Map ? error['code'] : null;
    if (code == 2007 || status == 429) return WeatherFailure.rateLimited;
    if (code == 1006) return WeatherFailure.notFound;
    if (status == 401 || status == 403) return WeatherFailure.badKey;
    return WeatherFailure.server;
  }
}
