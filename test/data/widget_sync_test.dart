import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/data/widget_sync.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';
import '../support/sample_forecast.dart';

void main() {
  Future<(TestApp, List<Map<String, dynamic>>)> open(WidgetTester t) async {
    final app = await TestApp.open(t,
        onRequest: (_) async => FakeService.reply(sampleForecast()));
    final sent = <Map<String, dynamic>>[];
    final s = app.services;
    final sync = WidgetSync(
      cities: s.cities,
      settings: s.settings,
      weather: s.weather,
      repo: s.repo,
      apiKey: 'SECRET',
      send: (data) async => sent.add(jsonDecode(data) as Map<String, dynamic>),
    );
    addTearDown(sync.dispose);
    return (app, sent);
  }

  testWidgets('sends the city, settings and stored forecast', (t) async {
    final (_, sent) = await open(t);
    expect(sent, hasLength(1));
    expect(sent.single['city'],
        {'key': 'id:1', 'query': 'id:1', 'name': 'London'});
    expect(sent.single['theme'], 'system');
    final saved = jsonDecode(sent.single['saved'] as String) as Map;
    expect(saved['fetched'], isA<int>());
    expect((saved['reply'] as Map)['forecast'], isNotNull);
  });

  testWidgets('looking at other hours sends nothing', (t) async {
    final (app, sent) = await open(t);
    for (var i = 1; i < 20; i++) {
      app.services.weather.selectHour(i);
    }
    app.services.weather.tick();
    expect(sent, hasLength(1));
  });

  testWidgets('units, theme and a new forecast each send once', (t) async {
    final (app, sent) = await open(t);
    final s = app.services;
    s.settings.setUnits(s.settings.units.copyWith(fahrenheit: true));
    expect(sent.last['fahrenheit'], isTrue);
    s.settings.setTheme(ThemeMode.dark);
    expect(sent.last['theme'], 'dark');
    expect(sent, hasLength(3));
    app.now = app.now.add(const Duration(minutes: 40));
    await s.weather.refresh();
    expect(sent, hasLength(4));
  });

  testWidgets('removing the last city clears the widgets', (t) async {
    final (app, sent) = await open(t);
    app.services.cities.remove('id:1');
    expect(sent.last['city'], isNull);
    expect(sent.last['saved'], isNull);
  });
}
