import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Spreads a change between light and dark as a circle from the last touch.
///
/// A plain blend would pass through one grey for both colours, and the page
/// would go blank halfway.
class NightTurn extends StatefulWidget {
  const NightTurn({super.key, required this.mode, required this.builder});

  final ThemeMode mode;

  /// Builds the app in the theme that should be on screen.
  final Widget Function(BuildContext context, ThemeMode mode) builder;

  @override
  State<NightTurn> createState() => _NightTurnState();
}

class _NightTurnState extends State<NightTurn>
    with SingleTickerProviderStateMixin {
  late final _spread = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 620))
    ..addStatusListener((s) {
      if (s.isCompleted) setState(_drop);
    });
  final _screen = GlobalKey();
  ui.Image? _before;
  Offset? _touch;

  bool _isDark(ThemeMode mode) => switch (mode) {
        ThemeMode.dark => true,
        ThemeMode.light => false,
        ThemeMode.system =>
          WidgetsBinding.instance.platformDispatcher.platformBrightness ==
              Brightness.dark,
      };

  @override
  void didUpdateWidget(NightTurn old) {
    super.didUpdateWidget(old);
    if (_isDark(old.mode) == _isDark(widget.mode)) return;
    final still = WidgetsBinding
        .instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    final before = still ? null : _capture();
    _drop();
    if (before == null) return;
    _before = before;
    _spread.forward(from: 0);
  }

  /// What is on screen now, a circle still spreading included.
  ui.Image? _capture() {
    final screen =
        _screen.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (screen == null || !screen.hasSize || screen.size.isEmpty) return null;
    var painted = true;
    assert(() {
      painted = !screen.debugNeedsPaint;
      return true;
    }());
    if (!painted) return null;
    return screen.toImageSync(pixelRatio: View.of(context).devicePixelRatio);
  }

  void _drop() {
    _spread.stop();
    _before?.dispose();
    _before = null;
  }

  @override
  void dispose() {
    _spread.dispose();
    _before?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) => _touch = e.localPosition,
        onPointerMove: (e) => _touch = e.localPosition,
        child: RepaintBoundary(
          key: _screen,
          child: Stack(
            fit: StackFit.expand,
            textDirection: TextDirection.ltr,
            children: [
              widget.builder(context, widget.mode),
              if (_before case final before?)
                IgnorePointer(
                  // Its own layer, so a new change can capture it midway.
                  child: RepaintBoundary(
                    child: CustomPaint(
                      key: const Key('night-turn'),
                      painter: _BeforePainter(before, _spread, _touch),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
}

/// The old screen, with a growing hole that shows the new one.
class _BeforePainter extends CustomPainter {
  _BeforePainter(this.image, this.spread, this.touch) : super(repaint: spread);

  final ui.Image image;
  final Animation<double> spread;
  final Offset? touch;

  @override
  void paint(Canvas canvas, Size size) {
    final from = touch ?? Offset(size.width / 2, size.height * 0.35);
    final far = Offset(max(from.dx, size.width - from.dx),
            max(from.dy, size.height - from.dy))
        .distance;
    final r = far * Curves.easeInOutCubic.transform(spread.value);
    final all = Offset.zero & size;
    canvas
      ..save()
      ..clipPath(Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(all)
        ..addOval(Rect.fromCircle(center: from, radius: r)))
      ..drawImageRect(
          image,
          Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
          all,
          Paint())
      ..restore();
  }

  @override
  bool shouldRepaint(_BeforePainter old) =>
      old.image != image || old.touch != touch;
}
