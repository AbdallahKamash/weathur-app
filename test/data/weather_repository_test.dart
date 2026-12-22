import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:weathur_app/data/weather_client.dart';
import 'package:weathur_app/data/weather_repository.dart';

import '../support/fakes.dart';
import '../support/sample_forecast.dart';

void main() {
  final now = DateTime.utc(2026, 12, 22, 15, 20);

  test('keeps each city apart, with when it was fetched', () async {
    final service = FakeService()
      ..onRequest = (r) async => FakeService.reply(
          sampleForecast(name: r.url.queryParameters['q']!));
    final repo = WeatherRepository(service.client, await tempBox(), now: () => now);
    expect(repo.cached('id:1'), isNull);
    await repo.refresh('id:1', 'one');
    await repo.refresh('id:2', 'two');
    expect(repo.cached('id:1')!.forecast.place.name, 'one');
    expect(repo.cached('id:2')!.forecast.place.name, 'two');
    expect(repo.cached('id:1')!.fetchedAt.isAtSameMomentAs(now), isTrue);
  });

  test('a failed refresh leaves the saved forecast alone', () async {
    final service = FakeService()
      ..onRequest = (_) async => FakeService.reply(sampleForecast());
    final repo = WeatherRepository(service.client, await tempBox(), now: () => now);
    await repo.refresh('id:1', 'x');
    service.onRequest = (r) async => throw http.ClientException('down', r.url);
    await expectLater(repo.refresh('id:1', 'x'), throwsA(isA<WeatherException>()));
    expect(repo.cached('id:1'), isNotNull);
  });

  test('damaged saved data counts as none', () async {
    final box = await tempBox();
    await box.put('id:1', '{broken');
    final repo = WeatherRepository(FakeService().client, box, now: () => now);
    expect(repo.cached('id:1'), isNull);
  });

  test('a reply without usable hours never replaces the saved one', () async {
    final service = FakeService()
      ..onRequest = (_) async => FakeService.reply(sampleForecast(name: 'good'));
    final repo = WeatherRepository(service.client, await tempBox(), now: () => now);
    await repo.refresh('id:1', 'x');
    service.onRequest = (_) async => http.Response('{}', 200);
    await expectLater(repo.refresh('id:1', 'x'), throwsA(isA<WeatherException>()));
    expect(repo.cached('id:1')!.forecast.place.name, 'good');
  });

  test('a saved reply without usable hours counts as none', () async {
    final box = await tempBox();
    await box.put('id:1', '{"fetched": 1, "reply": {}}');
    expect(WeatherRepository(FakeService().client, box, now: () => now).cached('id:1'), isNull);
  });

  test('still gives the forecast when it cannot be saved', () async {
    final box = await tempBox();
    final service = FakeService()
      ..onRequest = (_) async => FakeService.reply(sampleForecast(name: 'fresh'));
    final repo = WeatherRepository(service.client, box, now: () => now);
    await box.close();
    expect((await repo.refresh('id:1', 'x')).forecast.place.name, 'fresh');
  });
}
