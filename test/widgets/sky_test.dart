import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/theme/app_theme.dart';
import 'package:weathur_app/widgets/sky.dart';

void main() {
  const width = 360, height = 400;

  /// Pixels of a fully clouded sky, [seconds] into the drift.
  Future<bool Function(int x, int y)> clouds(WidgetTester t, int seconds,
      {bool inset = false}) async {
    await t.pumpWidget(MaterialApp(
      theme: appTheme(Brightness.light),
      home: Center(
        child: RepaintBoundary(
          key: const Key('sky'),
          child: SizedBox(
            width: width.toDouble(),
            height: height.toDouble(),
            child: Sky(cloud: 100, code: 1009, inset: inset),
          ),
        ),
      ),
    ));
    await t.pump(Duration(seconds: seconds));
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
    for (var s = 0; s < 90; s += 9) {
      final cloud = await clouds(t, s);
      expect([for (var x = 0; x < width; x++) cloud(x, height ~/ 2)],
          contains(true));
      for (final y in [0, height - 1]) {
        expect([
          for (var x = 0; x < width; x++) cloud(x, y)
        ], everyElement(isFalse), reason: 'row $y after $s s');
      }
    }
  });

  testWidgets('beside other content, none is cut off at the sides', (t) async {
    for (var s = 0; s < 90; s += 9) {
      final cloud = await clouds(t, s, inset: true);
      for (final x in [0, width - 1]) {
        expect([
          for (var y = 0; y < height; y++) cloud(x, y)
        ], everyElement(isFalse), reason: 'column $x after $s s');
      }
    }
  });
}
