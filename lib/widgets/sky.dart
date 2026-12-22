import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/data/weather_models.dart';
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

/// How much of everything the sky shows, taken from an hour's readings.
@immutable
class SkyLook {
  const SkyLook({
    this.clouds = 0,
    this.wind = 0,
    this.rain = 0,
    this.snow = 0,
    this.stars = 0,
    this.fog = 0,
    this.thunder = false,
  });

  factory SkyLook.of(Reading r) {
    const fog = {1030, 1135, 1147}, thunder = {1087, 1273, 1276, 1279, 1282};
    final cover = (r.cloud ?? 0).clamp(0, 100) / 100;
    final falling = fallingFor(r.code), mm = r.precipMm ?? 0;
    final drops = falling == Falling.nothing ? 0.0 : min(24 + mm * 22, 110.0);
    // Degrees say where the wind comes from, and east is to the right.
    final east = r.windDegree == null ? 1.0 : -sin(r.windDegree! * pi / 180);
    final speed = min(r.windKph ?? 0, 80.0);
    return SkyLook(
      clouds: (cover * 12).roundToDouble(),
      wind: speed * (east < 0 ? min(east, -0.3) : max(east, 0.3)),
      rain: falling == Falling.rain ? drops : 0,
      snow: falling == Falling.snow ? drops : 0,
      stars: r.isDay ? 0 : (1 - cover) * 60,
      fog: fog.contains(r.code) ? 1 : 0,
      thunder: thunder.contains(r.code),
    );
  }

  final double clouds;

  /// Kilometres an hour across the screen, above 0 to the right.
  final double wind;
  final double rain, snow, stars;

  /// 0 to 1.
  final double fog;
  final bool thunder;

  bool get moves => clouds > 0 || rain > 0 || snow > 0 || fog > 0 || thunder;

  /// This, a share [t] of the way to [to].
  SkyLook towards(SkyLook to, double t) {
    double ease(double a, double b) =>
        (b - a).abs() < 0.01 ? b : a + (b - a) * t;
    return SkyLook(
      clouds: ease(clouds, to.clouds),
      wind: ease(wind, to.wind),
      rain: ease(rain, to.rain),
      snow: ease(snow, to.snow),
      stars: ease(stars, to.stars),
      fog: ease(fog, to.fog),
      thunder: to.thunder,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SkyLook &&
      other.clouds == clouds &&
      other.wind == wind &&
      other.rain == rain &&
      other.snow == snow &&
      other.stars == stars &&
      other.fog == fog &&
      other.thunder == thunder;

  @override
  int get hashCode =>
      Object.hash(clouds, wind, rain, snow, stars, fog, thunder);
}

/// The weather of the chosen hour, filling the screen behind everything.
class Sky extends StatefulWidget {
  const Sky({super.key, required this.reading});

  final Reading reading;

  @override
  State<Sky> createState() => _SkyState();
}

class _SkyState extends State<Sky> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  late SkyLook _target = SkyLook.of(widget.reading);
  late final _air = _Air(_target);
  Duration _last = Duration.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(Sky old) {
    super.didUpdateWidget(old);
    _target = SkyLook.of(widget.reading);
    _run();
  }

  void _run() {
    if (Motion.reduced(context)) {
      _ticker.stop();
      _air.settle(_target);
    } else if (!_ticker.isActive && (_air.look != _target || _target.moves)) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration at) {
    // A long gap, as after a pause, must not throw everything forward.
    final dt = min((at - _last).inMicroseconds / 1e6, 0.1);
    _last = at;
    _air.advance(_target, dt);
    // A clear sky stands still, so it needs no more frames.
    if (_air.look == _target && !_target.moves) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _air.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ExcludeSemantics(
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size.infinite,
              painter: _SkyPainter(_air, Shades.of(context)),
            ),
          ),
        ),
      );
}

/// The look on screen and how far everything has travelled. Distances add up
/// frame by frame, so a change of speed never makes anything jump.
class _Air extends ChangeNotifier {
  _Air(this.look);

  SkyLook look;
  double drift = 0, fall = 0, time = 0;

  void advance(SkyLook target, double dt) {
    look = look.towards(target, 1 - exp(-dt * 4));
    drift += (look.wind.sign * 7 + look.wind * 0.7) * dt;
    fall += dt;
    time += dt;
    notifyListeners();
  }

  void settle(SkyLook target) {
    if (look == target) return;
    look = target;
    // Not at once: this can run while the page is being built.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (hasListeners) notifyListeners();
    });
  }
}

class _SkyPainter extends CustomPainter {
  _SkyPainter(this.air, this.colors) : super(repaint: air);

  final _Air air;
  final Shades colors;

  // The lobes of the original cloud artwork, in its 376 by 240 frame.
  static const _lobes = [
    (106.0, 88.0, 73.0),
    (224.0, 87.0, 87.0),
    (81.0, 157.0, 81.0),
    (193.0, 157.0, 83.0),
    (296.0, 159.0, 80.0),
  ];

  // Evenly spread, with no visible rows, and the same every time.
  static double _across(int i) => (0.5 + i * 0.7548777) % 1;
  static double _down(int i) => (0.5 + i * 0.5698403) % 1;

  /// How much of item [i] shows when there are [amount] of them.
  static double _share(double amount, int i) => (amount - i).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final look = air.look;
    _stars(canvas, size, look);
    _clouds(canvas, size, look, far: true);
    _fog(canvas, size, look);
    _clouds(canvas, size, look, far: false);
    if (look.thunder) _bolt(canvas, size);
    _rain(canvas, size, look);
    _snow(canvas, size, look);
  }

  void _stars(Canvas canvas, Size size, SkyLook look) {
    final paint = Paint()..color = colors.ghost;
    for (var i = 0; i < look.stars; i++) {
      canvas.drawCircle(Offset(_across(i) * size.width, _down(i) * size.height),
          (i % 5 == 0 ? 1.8 : 1.0) * _share(look.stars, i), paint);
    }
  }

  void _clouds(Canvas canvas, Size size, SkyLook look, {required bool far}) {
    final paint = Paint()..color = colors.mix(far ? 0.05 : 0.1);
    for (var i = 0; i < look.clouds; i++) {
      if (i.isOdd != far) continue;
      final room = min(size.shortestSide, 480.0);
      final width = room * ((far ? 0.2 : 0.38) + 0.16 * _across(i + 7));
      final span = size.width + width;
      final x =
          (_across(i) * span + air.drift * (far ? 0.4 : 1)) % span - width / 2;
      final tall = width * 240 / 376;
      final y = tall / 2 + 2 + (size.height - tall - 4) * _down(i);
      final scale = width / 376 * _share(look.clouds, i);
      for (final (dx, dy, r) in _lobes) {
        canvas.drawCircle(
            Offset(x + (dx - 188) * scale, y + (dy - 120) * scale),
            r * scale,
            paint);
      }
    }
  }

  void _fog(Canvas canvas, Size size, SkyLook look) {
    if (look.fog == 0) return;
    final pen = Paint()
      ..color = colors.mix(0.09 * look.fog)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 9; i++) {
      final long = size.width * (0.45 + 0.4 * _across(i));
      final span = size.width + long + 60;
      final way = i.isEven ? 1 : 0.55;
      final x =
          (_across(i + 3) * span + (air.drift + air.time * 5) * way) % span -
              long -
              30;
      final y = size.height * (i + 0.5) / 9;
      canvas.drawLine(Offset(x, y), Offset(x + long, y),
          pen..strokeWidth = i.isEven ? 26 : 14);
    }
  }

  /// One soft bolt every 7 seconds, each time in another place.
  void _bolt(Canvas canvas, Size size) {
    const every = 7.0;
    final turn = air.time ~/ every, t = air.time % every;
    final strength = air.time == 0
        ? 1.0
        : t < 1
            ? 0.0
            : t < 1.12
                ? (t - 1) / 0.12
                : max(0.0, 1 - (t - 1.12) / 0.7);
    if (strength == 0) return;
    final h = min(size.height * 0.2, 150.0), w = h * 0.5;
    final left = (size.width - w) * _across(turn + 1);
    final top = size.height * (0.06 + 0.12 * _down(turn));
    canvas.drawPath(
      Path()
        ..addPolygon([
          for (final (x, y) in const [
            (0.62, 0.0), (0.05, 0.58), (0.44, 0.58), //
            (0.3, 1.0), (0.95, 0.38), (0.54, 0.38), (0.86, 0.0),
          ])
            Offset(left + x * w, top + y * h),
        ], true),
      Paint()..color = colors.ghost.withValues(alpha: strength),
    );
  }

  void _rain(Canvas canvas, Size size, SkyLook look) {
    final pen = Paint()..strokeCap = StrokeCap.round;
    final slant = (look.wind / 90).clamp(-0.6, 0.6);
    for (var i = 0; i < look.rain; i++) {
      final near = i % 3 == 0;
      final long = near ? 18.0 : 11.0, span = size.height + 40;
      final gone = _down(i) * span + air.fall * (near ? 700 : 460);
      final y = gone % span - 20;
      // Somewhere else each time round.
      final x = (_across(i + 31 * (gone ~/ span)) * size.width + slant * y) %
          size.width;
      canvas.drawLine(
        Offset(x, y),
        Offset(x - slant * long, y - long),
        pen
          ..strokeWidth = (near ? 2.5 : 1.6) * _share(look.rain, i)
          ..color = near ? colors.ghost : colors.track,
      );
    }
  }

  void _snow(Canvas canvas, Size size, SkyLook look) {
    final paint = Paint();
    for (var i = 0; i < look.snow; i++) {
      final near = i % 3 == 0;
      final span = size.height + 20;
      final gone = _down(i) * span + air.fall * (near ? 62 : 38);
      final y = gone % span - 10;
      final sway = sin(air.time * 1.1 + i) * 9;
      final x = (_across(i + 31 * (gone ~/ span)) * size.width +
              sway +
              look.wind / 60 * y) %
          size.width;
      canvas.drawCircle(
        Offset(x, y),
        (near ? 3.2 : 1.9) * _share(look.snow, i),
        paint..color = near ? colors.ghost : colors.track,
      );
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.air != air || old.colors != colors;
}
