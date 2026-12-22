import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/data/weather_models.dart';
import 'package:weathur_app/screens/home_page.dart';
import 'package:weathur_app/widgets/sky.dart';
import 'package:weathur_app/widgets/tiles.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';
import '../support/sample_forecast.dart';

void main() {
  testWidgets('choosing an hour updates the dial and the hour tiles', (t) async {
    final app = await TestApp.open(t);
    expect(onDial('3 PM'), findsOneWidget);
    app.services.weather.selectHour(5); // 8 PM
    await settle(t);
    expect(onDial('8 PM'), findsOneWidget);
    expect(onDial('11°'), findsOneWidget);
    expect(onTile('Feels like', '10°'), findsOneWidget);
    expect(onTile('Rain', '20%'), findsOneWidget);
    expect(onTile('Wind', '30 km/h'), findsOneWidget);
    expect(onTile('UV', '0'), findsOneWidget);
  });

  testWidgets('changing units updates everything on the page', (t) async {
    final app = await TestApp.open(t, saved: sampleForecast(liveTemp: 10));
    expect(onDial('10°'), findsOneWidget);
    app.services.settings.setUnits(app.services.settings.units
        .copyWith(fahrenheit: true, miles: true, inches: true));
    await settle(t);
    expect(onDial('50°'), findsOneWidget);
    expect(onTile('Feels like', '57°'), findsOneWidget);
    expect(onTile('Wind', '7 mph'), findsOneWidget);
    app.services.weather.selectHour(1);
    await settle(t);
    expect(onTile('Rain', '0.00 in'), findsOneWidget);
    expect(onTile('Pressure', '29.9 in'), findsOneWidget);
    expect(onTile('Visibility', '6 mi'), findsOneWidget);
  });

  testWidgets('Now appears only away from the current hour', (t) async {
    await TestApp.open(t);
    expect(find.text('Now').hitTestable(), findsNothing);
    await t.tap(find.text('Later'));
    await settle(t);
    expect(onDial('4 PM'), findsOneWidget);
    await t.tap(find.text('Now'));
    await settle(t);
    expect(onDial('3 PM'), findsOneWidget);
    expect(find.text('Now').hitTestable(), findsNothing);
  });

  testWidgets('Earlier and Later stop at the ends', (t) async {
    final app = await TestApp.open(t);
    bool on(String label) =>
        t.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, label)).enabled;
    expect(on('Earlier'), isFalse);
    expect(on('Later'), isTrue);
    app.services.weather.selectHour(23);
    await t.pump();
    expect(on('Earlier'), isTrue);
    expect(on('Later'), isFalse);
  });

  testWidgets('lists the days returned, and a day opens at noon', (t) async {
    await TestApp.open(t);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Tomorrow'), findsOneWidget);
    expect(find.text('Thu'), findsOneWidget);
    expect(find.text('Fri'), findsNothing);
    await show(t, find.text('Thu'));
    await t.tap(find.text('Thu'));
    await settle(t);
    expect(onDial('12 PM'), findsOneWidget);
    expect(onDial('Thu'), findsOneWidget);
  });

  testWidgets('missing air quality and sunrise show a dash', (t) async {
    await TestApp.open(t,
        saved: sampleForecast(air: null, astro: const Astro()));
    expect(onTile('Air quality', '-'), findsOneWidget);
    expect(onTile('Sunrise', '-'), findsNWidgets(2));
  });

  test('UV ring is empty at 0 and full from 11', () {
    expect(UvRing.fill(null), 0);
    expect(UvRing.fill(0), 0);
    expect(UvRing.fill(5.5), closeTo(6 / 11, 0.001));
    expect(UvRing.fill(12), 1);
  });

  testWidgets('air quality says now for another hour', (t) async {
    final app = await TestApp.open(t);
    expect(onTile('Air quality', 'Good'), findsOneWidget);
    app.services.weather.selectHour(4);
    await t.pump();
    expect(onTile('Air quality, now', 'Good'), findsOneWidget);
  });

  testWidgets('pull down refreshes', (t) async {
    final app = await TestApp.open(t,
        onRequest: (_) async =>
            FakeService.reply(sampleForecast(liveTemp: 42)));
    expect(app.service.requests, isEmpty);
    await t.fling(find.text('UV'), const Offset(0, 400), 1000);
    await settle(t);
    await settle(t);
    expect(app.service.requests, hasLength(1));
    expect(onDial('42°'), findsOneWidget);
  });

  testWidgets('reduced motion stops everything that moves', (t) async {
    final app = await TestApp.open(t);
    app.services.weather.selectHour(8);
    await settle(t);
    expect(t.binding.transientCallbackCount, 0);
    expect(find.byKey(const Key('night-turn')), findsNothing);
  });

  testWidgets('clouds drift otherwise', (t) async {
    await TestApp.open(t, still: false);
    expect(t.binding.transientCallbackCount, greaterThan(0));
    expect(find.byType(Sky), findsOneWidget);
  });

  Brightness shown(WidgetTester t) =>
      Theme.of(t.element(find.byKey(const Key('dial-face')))).brightness;

  testWidgets('on Auto the app is dark for a night hour', (t) async {
    final app = await TestApp.open(t);
    expect(shown(t), Brightness.light);
    app.services.weather.selectHour(5); // 8 PM
    await settle(t);
    expect(shown(t), Brightness.dark);
    app.services.weather.backToNow();
    await settle(t);
    expect(shown(t), Brightness.light);
  });

  testWidgets('a theme chosen in settings wins over the hour', (t) async {
    final app = await TestApp.open(t);
    app.services.settings.setTheme(ThemeMode.light);
    app.services.weather.selectHour(5);
    await settle(t);
    expect(shown(t), Brightness.light);
    app.services.settings.setTheme(ThemeMode.dark);
    app.services.weather.backToNow();
    await settle(t);
    expect(shown(t), Brightness.dark);
  });

  testWidgets('night spreads over the old screen, then clears it', (t) async {
    final app = await TestApp.open(t, still: false);
    await settle(t);
    final old = find.byKey(const Key('night-turn'));
    app.services.weather.selectHour(5);
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(old, findsOneWidget);
    // Back again before it has finished.
    app.services.weather.backToNow();
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(old, findsOneWidget);
    await settle(t);
    expect(old, findsNothing);
    expect(shown(t), Brightness.light);
    expect(t.takeException(), isNull);
  });

  testWidgets('the small dial takes over once the dial is gone', (t) async {
    final app = await TestApp.open(t, size: const Size(360, 640));
    final bar = find.byKey(const Key('small-dial'));
    Finder inBar(String s) =>
        find.descendant(of: bar, matching: find.text(s));
    expect(bar, findsNothing);
    await show(t, find.text('Pressure'));
    await t.pump();
    expect(inBar('London'), findsOneWidget);
    expect(inBar('3 PM, Sunny'), findsOneWidget);
    expect(inBar('99°'), findsOneWidget);
    app.services.weather.selectHour(10); // 1 AM
    await t.pump();
    expect(inBar('Tomorrow 1 AM, Clear'), findsOneWidget);
    await t.tap(bar);
    await settle(t);
    expect(bar, findsNothing);
  });

  for (final (name, size, top, bottom) in [
    ('iPhone 17 Pro Max', const Size(440, 956), 62.0, 34.0),
    ('Pixel 10 Pro XL', const Size(448, 997), 50.0, 24.0),
  ]) {
    testWidgets('the small dial shows at the end of the page: $name',
        (t) async {
      await TestApp.open(t, size: size);
      final pad = FakeViewPadding(top: top, bottom: bottom);
      t.view
        ..padding = pad
        ..viewPadding = pad;
      await t.pump();
      expect(find.byKey(const Key('small-dial')), findsNothing);
      await t.dragFrom(const Offset(30, 850), const Offset(0, -800));
      await settle(t);
      expect(find.byKey(const Key('small-dial')), findsOneWidget);
    });
  }

  testWidgets('the small dial fits 200% text', (t) async {
    await TestApp.open(t,
        size: const Size(320, 640),
        text: 2,
        cities: [testCity(1, 'Llanfairpwllgwyngyll')]);
    await show(t, find.text('Pressure'));
    await t.pump();
    expect(find.byKey(const Key('small-dial')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('every tile opens its sheet except visibility and pressure',
      (t) async {
    await TestApp.open(t);
    for (final (label, inside) in [
      ('Feels like', 'Actual temperature'),
      ('Rain', 'Chance by hour'),
      ('Wind', 'Gusts'),
      ('UV', 'UV by hour'),
      ('Humidity', 'Dew point'),
      ('Air quality', 'Ozone'),
      ('Sunrise', 'Moon'),
    ]) {
      await show(t, find.text(label).first);
      await t.tap(find.text(label).first);
      await settle(t);
      expect(find.text(inside), findsOneWidget, reason: label);
      Navigator.of(t.element(find.text(inside))).pop();
      await settle(t);
    }
    for (final label in ['Visibility', 'Pressure']) {
      await show(t, find.text(label));
      await t.tap(find.text(label));
      await settle(t);
      expect(find.byType(BottomSheet), findsNothing, reason: label);
    }
  });

  testWidgets('a bar in a sheet selects its hour', (t) async {
    final app = await TestApp.open(t);
    await show(t, find.text('Rain'));
    await t.tap(find.text('Rain'));
    await settle(t);
    await t.tapAt(t.getBottomRight(find.text('Highest 23% at 11 PM')) +
        const Offset(0, 60));
    await settle(t);
    expect(app.services.weather.atNow, isFalse);
  });

  for (final (name, size, text) in [
    ('small phone', const Size(360, 640), 1.0),
    ('small phone, 200% text', const Size(360, 640), 2.0),
    ('large phone, 200% text', const Size(412, 915), 2.0),
    ('landscape', const Size(915, 412), 1.0),
    ('landscape, 200% text', const Size(800, 360), 2.0),
    ('tablet', const Size(900, 1100), 1.0),
  ]) {
    testWidgets('nothing overflows: $name', (t) async {
      final app = await TestApp.open(t,
          size: size, text: text, cities: [testCity(1, 'Llanfairpwllgwyngyll')]);
      app.services.weather.selectDay(1);
      await settle(t);
      expect(t.takeException(), isNull);
      for (final label in ['Rain', 'Wind', 'Sunrise']) {
        await show(t, find.text(label, skipOffstage: false).first);
        await t.tap(find.text(label).first);
        await settle(t);
        expect(t.takeException(), isNull, reason: label);
        Navigator.of(t.element(find.byType(BottomSheet))).pop();
        await settle(t);
      }
    });
  }

  testWidgets('wide windows put the dial beside the details', (t) async {
    await TestApp.open(t, size: const Size(900, 700));
    final dial = t.getRect(find.byKey(const Key('dial-face')));
    expect(t.getRect(find.text('Feels like')).left, greaterThan(dial.right));
    expect(t.getRect(find.text('Feels like')).top, lessThan(dial.bottom));
  });

  group('states', () {
    for (final (name, status, code, message, button) in [
      ('bad key', 401, 2006, "The weather service didn't accept this app's key.", 'Try again'),
      ('busy', 403, 2007, 'The weather service is busy. Try again in a little while.', 'Try again'),
      ('not found', 400, 1006, "We couldn't find weather for this city.", 'Choose a city'),
      ('server', 500, 0, "The weather service isn't responding.", 'Try again'),
    ]) {
      testWidgets(name, (t) async {
        await TestApp.open(t,
            hasSaved: false,
            onRequest: (_) async =>
                http.Response('{"error":{"code":$code}}', status));
        await settle(t);
        expect(find.text(message), findsOneWidget);
        expect(find.text(button), findsOneWidget);
      });
    }

    testWidgets('offline without data, then try again works', (t) async {
      final app = await TestApp.open(t, hasSaved: false);
      await settle(t);
      expect(find.text("You're offline, and there's no saved forecast yet."),
          findsOneWidget);
      app.service.onRequest = (_) async => FakeService.reply(sampleForecast());
      await t.tap(find.text('Try again'));
      await settle(t);
      expect(onDial('3 PM'), findsOneWidget);
    });

    testWidgets('loading shows the sun, not a blank page', (t) async {
      await TestApp.open(t,
          hasSaved: false, onRequest: (_) => Completer<http.Response>().future);
      expect(find.bySemanticsLabel('Loading weather'), findsOneWidget);
      await t.pump(const Duration(seconds: 16));
    });

    testWidgets('old data stays, with its age', (t) async {
      await TestApp.open(t, savedAge: const Duration(hours: 2));
      await settle(t);
      expect(onDial('3 PM'), findsOneWidget);
      expect(find.textContaining('Updated 2 h ago'), findsOneWidget);
      expect(find.textContaining("You're offline"), findsOneWidget);
    });
  });

  test('ages read naturally', () {
    expect(agoText(const Duration(seconds: 5)), 'just now');
    expect(agoText(const Duration(minutes: 35)), '35 min ago');
    expect(agoText(const Duration(hours: 2, minutes: 50)), '2 h ago');
    expect(agoText(const Duration(hours: 30)), 'yesterday');
    expect(agoText(const Duration(hours: 50)), '2 days ago');
  });

  testWidgets('the Rain tile shows the amount in the chosen unit', (t) async {
    final app = await TestApp.open(t,
        size: const Size(360, 640), saved: sampleForecast(rainMm: 25.4));
    app.services.weather.selectHour(1);
    await t.pump();
    expect(onTile('Rain', '25.4 mm'), findsOneWidget);
    app.services.settings
        .setUnits(app.services.settings.units.copyWith(inches: true));
    await t.pump();
    expect(onTile('Rain', '1.00 in'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
