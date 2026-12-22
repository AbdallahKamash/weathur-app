import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/theme/app_theme.dart';

/// The eight-ray sun in outline, its rays growing one after another.
class SunLoader extends StatefulWidget {
  const SunLoader({super.key, this.size = 180});

  final double size;

  @override
  State<SunLoader> createState() => _SunLoaderState();
}

class _SunLoaderState extends State<SunLoader>
    with SingleTickerProviderStateMixin {
  late final _grow =
      AnimationController(vsync: this, duration: const Duration(seconds: 2));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _grow
        ..stop()
        ..value = 0.7;
    } else if (!_grow.isAnimating) {
      _grow.repeat();
    }
  }

  @override
  void dispose() {
    _grow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading weather',
        child: Center(
          child: CustomPaint(
            size: Size.square(widget.size),
            painter: _SunPainter(_grow, Shades.of(context).ink),
          ),
        ),
      );
}

class _SunPainter extends CustomPainter {
  _SunPainter(this.grow, this.color) : super(repaint: grow);

  final Animation<double> grow;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2, c = size.center(Offset.zero);
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * 0.05;
    canvas.drawCircle(c, r * 0.5, pen);
    pen.strokeWidth = r * 0.13;
    for (var i = 0; i < 8; i++) {
      // In over the first half of the loop, out together at the end.
      final t = ((grow.value - i * 0.06) / 0.2).clamp(0.0, 1.0) *
          (1 - ((grow.value - 0.85) / 0.15).clamp(0.0, 1.0));
      if (t == 0) continue;
      final a = (i + 0.5) * pi / 4 - pi / 2;
      final way = Offset(cos(a), sin(a));
      canvas.drawLine(c + way * (r * 0.7),
          c + way * (r * (0.7 + 0.22 * Curves.easeOutQuart.transform(t))), pen);
    }
  }

  @override
  bool shouldRepaint(_SunPainter old) => old.color != color;
}
