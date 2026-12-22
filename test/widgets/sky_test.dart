import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/data/weather_models.dart';
import 'package:weathur_app/theme/app_theme.dart';
import 'package:weathur_app/widgets/sky.dart';

void main() {
  const width = 360, height = 400;

  /// Pixels of a fully clouded sky, [seconds] into the drift.
  Future<bool Function(int x, int y)> clouds(WidgetTester t, int seconds) async {
    await t.pumpWidget(MaterialApp(
      theme: appTheme(Brightness.light),
      home: Center(
        child: RepaintBoundary(
          key: const Key('sky'),
          child: SizedBox(
            width: width.toDouble(),
            height: height.toDouble(),
            child: const Sky(
                reading: Reading(
                    epoch: 0, time: '', cloud: 100, code: 1009, windKph: 30)),
          ),
        ),
      ),
    ));
    // Long frames are cut short, so time passes in small ones.
    for (var i = 0; i < seconds * 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    late ByteData data;
    await t.runAsync(() async {
      final image = await t
          .renderObject<RenderRepaintBoundary>(find.byKey(const Key('sky')))
          .toImage();
      data = (await image.toByteData())!;
      image.dispose();
    });
    return (x, y) => data.getUint8((y * width + x) * 4 + 3) > 0;
  }

  testWidgets('no cloud is cut off at the top or bottom', (t) async {
    for (var s = 0; s < 40; s += 8) {
      final cloud = await clouds(t, s == 0 ? 0 : 8);
      expect([
        for (var x = 0; x < width; x += 4)
          for (var y = 0; y < height; y += 4) cloud(x, y)
      ], contains(true));
      for (final y in [0, height - 1]) {
        expect([
          for (var x = 0; x < width; x++) cloud(x, y)
        ], everyElement(isFalse), reason: 'row $y after $s s');
      }
    }
  });

  Reading hour({
    int code = 1000,
    int cloud = 0,
    double? wind,
    int? from,
    double? mm,
    bool day = true,
  }) =>
      Reading(
          epoch: 0,
          time: '',
          code: code,
          cloud: cloud,
          windKph: wind,
          windDegree: from,
          precipMm: mm,
          isDay: day);

  test('the readings decide what the sky shows', () {
    SkyLook look(Reading r) => SkyLook.of(r);
    expect(look(hour(cloud: 50)).clouds, 6);
    // A west wind blows to the right.
    expect(look(hour(wind: 30, from: 270)).wind, 30);
    expect(look(hour(wind: 30, from: 90)).wind, -30);
    expect(look(hour()).wind, 0);
    final light = look(hour(code: 1183, mm: 0.2)).rain;
    final heavy = look(hour(code: 1195, mm: 3)).rain;
    expect(heavy, greaterThan(light));
    expect(look(hour(mm: 3)).rain, 0, reason: 'the condition is dry');
    expect(look(hour(code: 1219, mm: 1)).snow, greaterThan(0));
    expect(look(hour()).stars, 0);
    expect(look(hour(day: false)).stars, greaterThan(20));
    expect(look(hour(day: false, cloud: 100)).stars, 0);
    expect(look(hour(code: 1135)).fog, 1);
    expect(look(hour(code: 1276)).thunder, isTrue);
  });

  testWidgets('a clear sky needs no frames, and rain starts them', (t) async {
    Future<void> show(Reading r) =>
        t.pumpWidget(MaterialApp(home: Sky(reading: r)));
    await show(hour(day: false));
    await t.pump(const Duration(milliseconds: 100));
    expect(t.binding.transientCallbackCount, 0);
    await show(hour(code: 1183, mm: 1));
    await t.pump(const Duration(milliseconds: 100));
    expect(t.binding.transientCallbackCount, greaterThan(0));
    await show(hour());
    for (var i = 0; i < 60; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(t.binding.transientCallbackCount, 0);
  });
}
