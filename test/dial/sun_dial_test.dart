import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/dial/sun_dial.dart';
import 'package:weathur_app/logic/hour_window.dart';
import 'package:weathur_app/logic/units.dart';
import 'package:weathur_app/theme/app_theme.dart';

import '../support/sample_forecast.dart';

final window = nextHours(sampleForecast(), DateTime.utc(2026, 12, 22, 15, 20));

class _Host extends StatefulWidget {
  const _Host({required this.scroll, this.start = 0});
  final ScrollController scroll;
  final int start;
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late int selected = widget.start;
  @override
  Widget build(BuildContext context) => MaterialApp(
        theme: appTheme(Brightness.light),
        home: Scaffold(
          body: SingleChildScrollView(
            controller: widget.scroll,
            child: Column(children: [
              RepaintBoundary(
                key: const Key('shot'),
                child: SunDial(
                  window: window,
                  selected: selected,
                  units: const Units(),
                  onSelect: (i) => setState(() => selected = i),
                ),
              ),
              const SizedBox(height: 3000),
            ]),
          ),
        ),
      );
}

void main() {
  late ScrollController scroll;
  setUp(() => scroll = ScrollController());

  int selected(WidgetTester t) =>
      t.state<_HostState>(find.byType(_Host)).selected;

  Offset onRing(WidgetTester t, num clockHour, [double reach = 0.78]) {
    final box = t.getRect(find.byKey(const Key('dial-face')));
    final a = clockHour * 2 * pi / 24 - pi / 2;
    return box.center + Offset(cos(a), sin(a)) * (box.width / 2 * reach);
  }

  testWidgets('tapping the 6 PM ray selects 6 PM', (t) async {
    await t.pumpWidget(_Host(scroll: scroll));
    await t.tapAt(onRing(t, 18));
    expect(slotLabel(window.slots[selected(t)]), '6 PM');
  });

  testWidgets('dragging along the ring changes hour and does not scroll',
      (t) async {
    await t.pumpWidget(_Host(scroll: scroll));
    final g = await t.startGesture(onRing(t, 15));
    for (var h = 15.0; h <= 20; h += 0.25) {
      await g.moveTo(onRing(t, h));
    }
    await g.up();
    await t.pump();
    expect(window.slots[selected(t)].clockHour, 20);
    expect(scroll.offset, 0);
  });

  testWidgets('dragging from the disc scrolls and keeps the hour', (t) async {
    await t.pumpWidget(_Host(scroll: scroll));
    final centre = t.getCenter(find.byKey(const Key('dial-face')));
    await t.dragFrom(centre, const Offset(0, -200));
    await t.pump();
    expect(scroll.offset, greaterThan(100));
    expect(selected(t), 0);
  });

  testWidgets('dragging past the last hour stays there', (t) async {
    await t.pumpWidget(_Host(scroll: scroll, start: 22));
    final g = await t.startGesture(onRing(t, 13));
    for (var h = 13.0; h <= 18; h += 0.25) {
      await g.moveTo(onRing(t, h));
    }
    await g.up();
    expect(selected(t), 23);
  });

  testWidgets('screen readers can step through the hours', (t) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(_Host(scroll: scroll));
    final node = t.getSemantics(find.byType(SunDial));
    expect(node.value, '3 PM, 99 degrees, sunny, 10% rain');
    t.binding.renderViews.first.owner!.semanticsOwner!
        .performAction(node.id, SemanticsAction.increase);
    await t.pump();
    expect(selected(t), 1);
    handle.dispose();
  });

  testWidgets('one haptic per hour change', (t) async {
    final calls = <MethodCall>[];
    t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'HapticFeedback.vibrate') calls.add(c);
      return null;
    });
    await t.pumpWidget(_Host(scroll: scroll));
    final g = await t.startGesture(onRing(t, 15));
    for (var h = 15.0; h <= 18; h += 0.1) {
      await g.moveTo(onRing(t, h));
    }
    await g.up();
    expect(selected(t), 3);
    expect(calls, hasLength(3));
  });

  testWidgets('the ring is at least 48 deep on a small phone', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_Host(scroll: scroll));
    final r = t.getSize(find.byKey(const Key('dial-face'))).width / 2;
    expect(r * (1 - ringInner), greaterThanOrEqualTo(48));
  });

  testWidgets('a night hour shades part of the disc and leaves no hole',
      (t) async {
    Future<Color> pixel() async {
      await t.pump(); // Starts the turn.
      await t.pump(const Duration(seconds: 1));
      final boundary =
          t.renderObject<RenderRepaintBoundary>(find.byKey(const Key('shot')));
      final face = t.getRect(find.byKey(const Key('dial-face')));
      final top = t.getTopLeft(find.byKey(const Key('shot')));
      const a = moonBiteAngle;
      final p = face.center -
          top +
          Offset(cos(a), sin(a)) * (face.width / 2 * discRadius * 0.93);
      late Color c;
      await t.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        final i = (p.dy.round() * image.width + p.dx.round()) * 4;
        c = Color.fromARGB(data!.getUint8(i + 3), data.getUint8(i),
            data.getUint8(i + 1), data.getUint8(i + 2));
      });
      return c;
    }

    await t.pumpWidget(_Host(scroll: scroll));
    final day = await pixel();
    expect(day.a, 1);
    await t.tapAt(onRing(t, 21));
    final night = await pixel();
    expect(night.a, 1, reason: 'the disc stays whole');
    expect(night, isNot(day), reason: 'its dark side is shaded');
  });
}
