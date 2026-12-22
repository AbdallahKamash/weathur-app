import 'dart:math';
import 'dart:ui';

import 'package:flutter/rendering.dart';
import 'package:weathur_app/logic/dial_geometry.dart';
import 'package:weathur_app/theme/app_theme.dart';

/// Radii as a share of half the dial's width.
const discRadius = 0.5, ringInner = 0.53, _rayStart = 0.64;

/// Where the moon's dark side is centred, in canvas radians (up and to the right).
const moonBiteAngle = -0.65;

enum RayTone { none, past, night, day }

/// Everything the dial draws, by clock hour, so one look can blend into another.
class DialLook {
  const DialLook({
    required this.lengths,
    required this.tones,
    required this.chosen,
    required this.moon,
    required this.seam,
  });

  /// 0 to 1, or below 0 when the hour has no data.
  final List<double> lengths;
  final List<Color> tones;

  /// How selected each ray is, 0 to 1.
  final List<double> chosen;
  final double moon;

  /// Clock hour the 24 hours start at, or null when fewer are shown.
  final int? seam;

  static DialLook lerp(DialLook a, DialLook b, double t) => DialLook(
        lengths: [
          for (var i = 0; i < 24; i++)
            lerpDouble(a.lengths[i], b.lengths[i], t)!,
        ],
        tones: [
          for (var i = 0; i < 24; i++) Color.lerp(a.tones[i], b.tones[i], t)!,
        ],
        chosen: [
          for (var i = 0; i < 24; i++) lerpDouble(a.chosen[i], b.chosen[i], t)!,
        ],
        moon: lerpDouble(a.moon, b.moon, t)!,
        seam: b.seam,
      );
}

class DialPainter extends CustomPainter {
  const DialPainter(this.look, this.colors);

  final DialLook look;
  final Shades colors;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2, c = size.center(Offset.zero);
    Offset at(double hour, double reach) {
      final a = hour * hourAngle - pi / 2;
      return c + Offset(cos(a), sin(a)) * (r * reach);
    }

    final ray = Paint()..strokeCap = StrokeCap.round;
    for (var h = 0; h < 24; h++) {
      final length = look.lengths[h], pick = look.chosen[h];
      if (length < 0) continue;
      final width = r * lerpDouble(h % 3 == 0 ? 0.078 : 0.044, 0.105, pick)!;
      final end = 0.70 + 0.19 * length + 0.04 * pick;
      ray
        ..strokeWidth = width
        ..color = Color.lerp(look.tones[h], colors.ink, pick)!;
      canvas.drawLine(at(h + 0.0, _rayStart), at(h + 0.0, end), ray);
    }
    if (look.seam case final hour?) {
      canvas.drawLine(
          at(hour - 0.5, 0.6),
          at(hour - 0.5, 0.93),
          Paint()
            ..strokeWidth = 1.5
            ..color = colors.mid);
    }

    final disc = Path()
      ..addOval(Rect.fromCircle(center: c, radius: r * discRadius));
    if (look.moon == 0) {
      canvas.drawPath(disc, Paint()..color = colors.ink);
      return;
    }
    // The dark side slides in from outside. It is shaded rather than cut out,
    // so the disc always looks whole.
    final away = lerpDouble(1.75, 1.33, look.moon)! * r * discRadius;
    final dark = Path()
      ..addOval(Rect.fromCircle(
        center: c + Offset(cos(moonBiteAngle), sin(moonBiteAngle)) * away,
        radius: r * discRadius * 0.66,
      ));
    canvas.drawPath(disc, Paint()..color = colors.ghost);
    canvas.drawPath(Path.combine(PathOperation.difference, disc, dark),
        Paint()..color = colors.ink);
  }

  @override
  bool shouldRepaint(DialPainter old) =>
      old.look != look || old.colors != colors;
}
