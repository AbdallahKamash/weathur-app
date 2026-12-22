import 'dart:math';
import 'dart:ui';

import 'package:flutter/animation.dart';
import 'package:flutter/rendering.dart';
import 'package:weathur_app/logic/dial_geometry.dart';
import 'package:weathur_app/logic/hour_window.dart';
import 'package:weathur_app/theme/app_theme.dart';

/// Radii as a share of half the dial's width.
const discRadius = 0.5, ringInner = 0.53, _rayStart = 0.64;

/// Where the moon's dark side is centred, in canvas radians (up and to the right).
const moonBiteAngle = -0.65;

/// Everything the dial draws, by clock hour, so one look can blend into another.
class DialLook {
  const DialLook({
    required this.lengths,
    required this.tones,
    required this.chosen,
    required this.moon,
    required this.seam,
  });

  factory DialLook.of(HourWindow window, int selected) {
    final slots = window.slots;
    final lengths = List.filled(24, -0.01), chosen = List.filled(24, 0.0);
    final tones = List.filled(24, 0.0);
    final rays = rayLengths([for (final s in slots) s.reading.tempC]);
    for (final (i, s) in slots.indexed) {
      lengths[s.clockHour] = rays[i] ?? -0.01;
      tones[s.clockHour] = s.isPast
          ? Shades.ghostTone
          : s.reading.isDay
              ? Shades.midTone
              : Shades.faintTone;
      if (i == selected) chosen[s.clockHour] = 1;
    }
    return DialLook(
      lengths: lengths,
      tones: tones,
      chosen: chosen,
      moon: slots[selected].reading.isDay ? 0 : 1,
      seam: slots.length == 24 ? slots.first.clockHour : null,
    );
  }

  /// 0 to 1, or below 0 when the hour has no data.
  final List<double> lengths;

  /// Strength of each ray's grey, so a change of theme is no change of look.
  final List<double> tones;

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
          for (var i = 0; i < 24; i++) lerpDouble(a.tones[i], b.tones[i], t)!,
        ],
        chosen: [
          for (var i = 0; i < 24; i++) lerpDouble(a.chosen[i], b.chosen[i], t)!,
        ],
        moon: lerpDouble(a.moon, b.moon, t)!,
        seam: b.seam,
      );
}

class DialPainter extends CustomPainter {
  const DialPainter(this.look, this.colors, {this.opened = 1});

  final DialLook look;
  final Shades colors;

  /// How far the rays have grown out of the disc, one after another.
  final double opened;

  double _grown(int hour) {
    if (opened == 1) return 1;
    final turn = (hour - (look.seam ?? 0)) % 24 / 24;
    return Curves.easeOutCubic
        .transform((opened * 1.7 - turn * 0.7).clamp(0.0, 1.0));
  }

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
      final grown = _grown(h);
      if (length < 0 || grown == 0) continue;
      final width = r *
          lerpDouble(h % 3 == 0 ? 0.078 : 0.044, 0.105, pick)! *
          min(1, grown * 2);
      final end =
          lerpDouble(_rayStart, 0.70 + 0.19 * length + 0.04 * pick, grown)!;
      ray
        ..strokeWidth = width
        ..color = colors.mix(lerpDouble(look.tones[h], 1, pick)!);
      canvas.drawLine(at(h + 0.0, _rayStart), at(h + 0.0, end), ray);
    }
    if (look.seam case final hour? when opened == 1) {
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
      old.look != look || old.colors != colors || old.opened != opened;
}
