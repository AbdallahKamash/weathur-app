import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weathur_app/data/location_source.dart';
import 'package:weathur_app/data/weather_client.dart';
import 'package:weathur_app/data/weather_repository.dart';
import 'package:weathur_app/state/cities_controller.dart';
import 'package:weathur_app/state/weather_controller.dart';

import '../support/fakes.dart';
import '../support/sample_forecast.dart';

City city(int id) =>
    City(id: id, name: 'City $id', region: '', country: '', lat: 1, lon: 2);

void main() {
  late DateTime now;
  late FakeService service;
  late WeatherRepository repo;
  late CitiesController cities;
  late FakeLocation location;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    now = DateTime.utc(2026, 12, 22, 15, 20);
    service = FakeService()
      ..onRequest = (r) async => FakeService.reply(
          sampleForecast(name: r.url.queryParameters['q']!));
    repo = WeatherRepository(service.client, await tempBox(), now: () => now);
    cities = CitiesController(await SharedPreferences.getInstance());
    location = FakeLocation(const LocationResult.at(32.9, 13.2));
  });

  WeatherController make() => WeatherController(
      repo: repo, cities: cities, location: location, now: () => now);

  Future<void> settle(WeatherController w) async {
    do {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    } while (w.loading);
  }

  test('shows the saved forecast before the network answers', () async {
    await repo.refresh('id:1', 'saved');
    now = now.add(const Duration(minutes: 40));
    final reply = Completer<http.Response>();
    service.onRequest = (_) => reply.future;
    cities.add(city(1));
    final w = make();
    expect(w.forecast!.place.name, 'saved');
    expect(w.loading, isTrue);
    reply.complete(FakeService.reply(sampleForecast(name: 'fresh')));
    await settle(w);
    expect(w.forecast!.place.name, 'fresh');
    expect(w.loading, isFalse);
  });

  test('a failed refresh keeps old data and says why', () async {
    await repo.refresh('id:1', 'saved');
    now = now.add(const Duration(hours: 2));
    service.onRequest = (r) async => throw http.ClientException('x', r.url);
    cities.add(city(1));
    final w = make();
    await settle(w);
    expect(w.forecast!.place.name, 'saved');
    expect(w.failure, WeatherFailure.offline);
    expect(w.hasHours, isTrue);
    expect(now.difference(w.updatedAt!), const Duration(hours: 2));
  });

  test('a late reply for the previous city is ignored', () async {
    final first = Completer<http.Response>(), second = Completer<http.Response>();
    service.onRequest = (r) =>
        r.url.queryParameters['q'] == 'id:1' ? first.future : second.future;
    final w = make();
    cities.add(city(1));
    cities.add(city(2));
    second.complete(FakeService.reply(sampleForecast(name: 'two')));
    await settle(w);
    first.complete(FakeService.reply(sampleForecast(name: 'one')));
    await settle(w);
    expect(w.forecast!.place.name, 'two');
    expect(w.loading, isFalse);
  });

  test('switching city never shows the old city meanwhile', () async {
    cities.add(city(1));
    final w = make();
    await settle(w);
    service.onRequest = (_) => Completer<http.Response>().future;
    cities.add(city(2));
    expect(w.forecast, isNull);
    expect(w.loading, isTrue);
  });

  test('refreshes on resume only after 30 minutes', () async {
    cities.add(city(1));
    final w = make();
    await settle(w);
    expect(service.requests, hasLength(1));
    now = now.add(const Duration(minutes: 29));
    w.onResume();
    await settle(w);
    expect(service.requests, hasLength(1));
    now = now.add(const Duration(minutes: 2));
    w.onResume();
    await settle(w);
    expect(service.requests, hasLength(2));
  });

  test('returns to now after 10 minutes away, not before', () async {
    cities.add(city(1));
    final w = make();
    await settle(w);
    w..selectHour(5)..onPause();
    now = now.add(const Duration(minutes: 9));
    w.onResume();
    expect(w.selected, 5);
    w.onPause();
    now = now.add(const Duration(minutes: 11));
    w.onResume();
    expect(w.atNow, isTrue);
    expect(w.selected, 0);
  });

  test('a chosen hour stays chosen through a refresh and the next hour', () async {
    cities.add(city(1));
    final w = make();
    await settle(w);
    w.selectHour(5);
    expect(w.slot!.clockHour, 20);
    now = now.add(const Duration(hours: 1));
    w.tick();
    expect(w.slot!.clockHour, 20);
    expect(w.selected, 4);
    await w.refresh();
    expect(w.slot!.clockHour, 20);
  });

  test('now moves on by itself', () async {
    cities.add(city(1));
    final w = make();
    await settle(w);
    now = now.add(const Duration(hours: 1));
    w.tick();
    expect(w.atNow, isTrue);
    expect(w.slot!.clockHour, 16);
  });

  test('a chosen day starts at noon and back to now leaves it', () async {
    cities.add(city(1));
    final w = make();
    await settle(w);
    w.selectDay(1);
    expect(w.slot!.clockHour, 12);
    expect(w.slot!.dayOffset, 1);
    expect(w.atNow, isFalse);
    expect(w.dayIndex, 1);
    w.backToNow();
    expect(w.slot!.clockHour, 15);
    expect(w.dayIndex, isNull);
  });

  test('current location is asked for without a prompt', () async {
    cities.setHere(1, 2);
    final w = make();
    await settle(w);
    expect(location.asked, [false]);
    expect(service.requests.single.queryParameters['q'], '32.9,13.2');
    expect(cities.cities.first.name, '32.9,13.2');
  });

  test('uses the last known place when location fails', () async {
    location.result = const LocationResult.failed(LocationStatus.unavailable);
    cities.setHere(1, 2);
    final w = make();
    await settle(w);
    expect(service.requests.single.queryParameters['q'], '1.0,2.0');
    expect(w.failure, isNull);
  });

  test('no city means no data and no request', () async {
    final w = make();
    await settle(w);
    expect(w.forecast, isNull);
    expect(service.requests, isEmpty);
    cities.add(city(1));
    await settle(w);
    cities.remove('id:1');
    expect(w.forecast, isNull);
    expect(w.loading, isFalse);
  });

  test('an unexpected error ends loading instead of hanging', () async {
    final broken = _BrokenRepo(service.client, await tempBox(), now: () => now);
    cities.add(city(1));
    final w = WeatherController(
        repo: broken, cities: cities, location: location, now: () => now);
    await settle(w);
    expect(w.loading, isFalse);
    expect(w.failure, WeatherFailure.server);
  }, timeout: const Timeout(Duration(seconds: 5)));
}

class _BrokenRepo extends WeatherRepository {
  _BrokenRepo(super.client, super.box, {required super.now});

  @override
  Future<SavedForecast> refresh(String cityKey, String query) async =>
      throw const FormatException('odd reply');
}
