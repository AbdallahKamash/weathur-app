import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/sample_forecast.dart';

void main() {
  testWidgets('each choice changes the app at once', (t) async {
    final app = await TestApp.open(t, saved: sampleForecast(liveTemp: 10));
    await t.tap(find.byTooltip('Settings'));
    await settle(t);
    for (final choice in ['°F', 'Miles', 'Inches', 'Dark']) {
      await t.tap(find.text(choice));
      await settle(t);
    }
    final s = app.services.settings;
    expect([s.units.fahrenheit, s.units.miles, s.units.inches], everyElement(isTrue));
    expect(onDial('50°'), findsOneWidget);
    expect(Theme.of(t.element(find.byType(BottomSheet))).brightness, Brightness.dark);
  });

  testWidgets('200% text does not overflow', (t) async {
    await TestApp.open(t, text: 2, size: const Size(360, 640));
    await t.tap(find.byTooltip('Settings'));
    await settle(t);
    expect(t.takeException(), isNull);
  });
}
