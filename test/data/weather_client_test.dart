import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:weathur_app/data/weather_client.dart';
import 'package:weathur_app/data/weather_models.dart';

Map<String, dynamic> fixture() =>
    jsonDecode(File('test/fixtures/forecast.json').readAsStringSync())
        as Map<String, dynamic>;

http.Response jsonReply(Object body, [int status = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(body)), status,
    headers: {'content-type': 'application/json; charset=utf-8'});

WeatherClient clientFor(Future<http.Response> Function(http.Request) handler) =>
    WeatherClient(MockClient(handler), apiKey: 'SECRET');

Matcher failsWith(WeatherFailure f) =>
    throwsA(isA<WeatherException>().having((e) => e.failure, 'failure', f));

void main() {
  test('parses a real reply', () {
    final f = Forecast.fromJson(fixture());
    expect(f.place.name, 'London');
    expect(f.place.tzId, 'Europe/London');
    expect(f.days, hasLength(3));
    expect(f.days.map((d) => d.hours.length), everyElement(24));
    expect(f.days.first.hours.first.rainChance, isNotNull);
    expect(f.current.air!.epa, inInclusiveRange(1, 6));
    expect(f.updatedEpoch, f.current.epoch);
  });

  test('missing air quality gives null', () {
    final json = fixture();
    (json['current'] as Map).remove('air_quality');
    expect(Forecast.fromJson(json).current.air, isNull);
  });

  test('missing readings give null instead of a made-up value', () {
    final json = fixture();
    (json['current'] as Map)
      ..remove('uv')
      ..remove('temp_c');
    final f = Forecast.fromJson(json);
    expect(f.current.uv, isNull);
    expect(f.current.tempC, isNull);
  });

  test('"No sunrise" gives null', () {
    final json = fixture();
    final day = (json['forecast'] as Map)['forecastday'][0] as Map;
    (day['astro'] as Map)['sunrise'] = 'No sunrise';
    expect(Forecast.fromJson(json).days.first.astro.sunrise, isNull);
    expect(Forecast.fromJson(json).days.first.astro.sunset, isNotNull);
  });

  test('asks for five days with air quality', () async {
    late Uri asked;
    await clientFor((r) async {
      asked = r.url;
      return jsonReply(fixture());
    }).forecast('id:42');
    expect(asked.path, '/v1/forecast.json');
    expect(asked.queryParameters,
        {'key': 'SECRET', 'q': 'id:42', 'days': '5', 'aqi': 'yes', 'alerts': 'no'});
  });

  test('builds queries for saved and current places', () {
    expect(placeQuery(id: 42, lat: 1, lon: 2), 'id:42');
    expect(placeQuery(lat: 32.89, lon: 13.18), '32.89,13.18');
  });

  test('search returns places with region and country', () async {
    final body = jsonDecode(File('test/fixtures/search.json').readAsStringSync());
    final places = await clientFor((_) async => jsonReply(body as Object)).search('tripoli');
    expect(places.first.id, 1480351);
    expect(places.first.region, 'Tarabulus');
    expect(places.first.country, 'Libya');
  });

  group('maps failures', () {
    void maps(String name, int status, int code, WeatherFailure expected) {
      test(name, () async {
        final c = clientFor((_) async =>
            jsonReply({'error': {'code': code, 'message': 'x'}}, status));
        await expectLater(c.forecast('x'), failsWith(expected));
      });
    }

    maps('401 to bad key', 401, 2006, WeatherFailure.badKey);
    maps('403 disabled key to bad key', 403, 2008, WeatherFailure.badKey);
    maps('403 quota to rate limited', 403, 2007, WeatherFailure.rateLimited);
    maps('400 unknown place to not found', 400, 1006, WeatherFailure.notFound);
    maps('500 to server', 500, 9999, WeatherFailure.server);

    test('a reply that is not JSON to server', () async {
      final c = clientFor((_) async => http.Response('<html>', 200));
      await expectLater(c.forecast('x'), failsWith(WeatherFailure.server));
    });

    test('a connection problem to offline', () async {
      final c = clientFor((r) async => throw http.ClientException('down', r.url));
      await expectLater(c.forecast('x'), failsWith(WeatherFailure.offline));
    });

    testWidgets('no reply for 15 seconds to offline', (tester) async {
      final c = clientFor((_) => Completer<http.Response>().future);
      Object? caught;
      unawaited(c.forecast('x').then((_) {}, onError: (Object e) => caught = e));
      await tester.pump(const Duration(seconds: 14));
      expect(caught, isNull);
      await tester.pump(const Duration(seconds: 2));
      expect((caught! as WeatherException).failure, WeatherFailure.offline);
    });
  });

  test('exception text never contains the key', () async {
    final c = clientFor((r) async => throw http.ClientException('down', r.url));
    try {
      await c.forecast('x');
      fail('should throw');
    } on WeatherException catch (e) {
      expect(e.toString(), isNot(contains('SECRET')));
    }
  });

  test('an hour without a readable time is skipped', () {
    final json = fixture();
    final hours = (json['forecast'] as Map)['forecastday'][0]['hour'] as List;
    (hours[3] as Map).remove('time');
    (hours[4] as Map)['time'] = 'soon';
    expect(Forecast.fromJson(json).days.first.hours, hasLength(22));
  });
}
