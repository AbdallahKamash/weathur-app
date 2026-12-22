import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/data/location_source.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';
import '../support/sample_forecast.dart';

void main() {
  testWidgets('is still within 1.2 seconds', (t) async {
    await TestApp.open(t, cities: [], still: false);
    await t.pump(const Duration(milliseconds: 1200));
    await t.pump();
    expect(t.binding.transientCallbackCount, 0);
    expect(find.text('Use my location').hitTestable(), findsOneWidget);
  });

  for (final status in [
    LocationStatus.denied,
    LocationStatus.deniedForever,
    LocationStatus.unavailable,
  ]) {
    testWidgets('$status still reaches city search', (t) async {
      await TestApp.open(t, cities: [], location: status);
      await t.tap(find.text('Use my location'));
      await settle(t);
      expect(find.textContaining('hoose a city'), findsNWidgets(2));
      await t.tap(find.text('Choose a city'));
      await settle(t);
      expect(find.byType(TextField), findsOneWidget);
    });
  }

  testWidgets('location opens the forecast', (t) async {
    final app = await TestApp.open(t,
        cities: [],
        location: LocationStatus.found,
        onRequest: (_) async => FakeService.reply(sampleForecast()));
    await t.tap(find.text('Use my location'));
    await settle(t);
    expect(app.location.asked.first, isTrue);
    expect(onDial('3 PM'), findsOneWidget);
    expect(find.text('Testville'), findsOneWidget);
  });

  for (final size in [const Size(360, 640), const Size(800, 360)]) {
    testWidgets('fits $size at 200% text', (t) async {
      await TestApp.open(t, cities: [], size: size, text: 2);
      expect(t.takeException(), isNull);
    });
  }
}
