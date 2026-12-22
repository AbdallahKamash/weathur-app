import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/theme/app_theme.dart';

enum Falling { nothing, rain, snow }

Falling fallingFor(int code) {
  const snow = {1066, 1114, 1117, 1255, 1258, 1279, 1282};
  const rain = {
    1063, 1069, 1072, 1204, 1207, 1237, 1240, 1243, 1246, //
    1249, 1252, 1261, 1264, 1273, 1276,
  };
  if (snow.contains(code) || (code >= 1210 && code <= 1225)) {
    return Falling.snow;
  }
  if (rain.contains(code) || (code >= 1150 && code <= 1201)) {
    return Falling.rain;
  }
  return Falling.nothing;
}

/// Clouds drifting behind the dial, as many as the hour has cloud cover.
class Sky extends StatefulWidget {
  const Sky(
      {super.key, required this.cloud, required this.code, this.inset = false});

  final int? cloud;
  final int code;

  /// Keeps clouds off the sides, for when those aren't the screen's edges.
  final bool inset;

  @override
  State<Sky> createState() => _SkyState();
}

class _SkyState extends State<Sky> with SingleTickerProviderStateMixin {
  late final _drift =
      AnimationController(vsync: this, duration: const Duration(seconds: 90));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _drift.stop();
    } else if (!_drift.isAnimating) {
      _drift.repeat();
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Shades.of(context);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: ((widget.cloud ?? 0) / 100 * 12).roundToDouble()),
            duration: Motion.reduced(context) ? Duration.zero : Motion.turn,
            builder: (context, amount, _) => CustomPaint(
              size: Size.infinite,
              painter: _SkyPainter(_drift, amount, fallingFor(widget.code),
                  widget.inset, c.cloud, c.ghost),
            ),
          ),
        ),
      ),
    );
  }
}

class _SkyPainter extends CustomPainter {
  _SkyPainter(
      this.drift, this.amount, this.falling, this.inset, this.cloud, this.drop)
      : super(repaint: drift);

  final Animation<double> drift;
  final double amount;
  final Falling falling;
  final bool inset;
  final Color cloud, drop;

  // The lobes of the original cloud artwork, in its 376 by 240 frame.
  static const _lobes = [
    (106.0, 88.0, 73.0),
    (224.0, 87.0, 87.0),
    (81.0, 157.0, 81.0),
    (193.0, 157.0, 83.0),
    (296.0, 159.0, 80.0),
  ];

  // Scattered, but the same every time.
  static double _scatter(int i, int salt) => ((i * 37 + salt * 61) % 101) / 101;

  /// Centre of a cloud that stays whole inside [space].
  static double _within(double space, double cloud, double t) =>
      cloud / 2 + 2 + (space - cloud - 4) * t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final paint = Paint()..color = cloud;
    for (var i = 0; i < amount; i++) {
      final along = (drift.value * (1 + i % 2) + _scatter(i, 1)) % 1;
      var shown = (amount - i).clamp(0.0, 1.0);
      // With no screen edge to drift behind, clouds grow and shrink instead.
      if (inset) shown *= min(1.0, min(along, 1 - along) * 10);
      final width = 90 + 80 * _scatter(i, 3), scale = width / 376 * shown;
      final x = inset
          ? _within(size.width, width, along)
          : along * (size.width + width) - width / 2;
      final y = _within(size.height, width * 240 / 376, _scatter(i, 2));
      for (final (dx, dy, r) in _lobes) {
        canvas.drawCircle(
            Offset(x + (dx - 188) * scale, y + (dy - 120) * scale),
            r * scale,
            paint);
      }
    }
    if (falling == Falling.nothing) return;
    final snow = falling == Falling.snow;
    final pen = Paint()
      ..color = drop
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 36; i++) {
      final x = size.width * _scatter(i, 5);
      final speed = snow ? 14 + i % 5 : 70 + i % 9;
      final y =
          ((drift.value * speed + _scatter(i, 7)) % 1) * (size.height + 20) -
              10;
      if (snow) {
        canvas.drawCircle(Offset(x, y), 2.5, pen);
      } else {
        canvas.drawLine(Offset(x, y), Offset(x - 3, y + 12), pen);
      }
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.amount != amount ||
      old.falling != falling ||
      old.inset != inset ||
      old.cloud != cloud ||
      old.drop != drop;
}
