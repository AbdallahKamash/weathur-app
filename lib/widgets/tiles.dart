import 'dart:math';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/theme/app_theme.dart';

double textScaleOf(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(16) / 16;

/// Equal tiles in rows, all as tall as the tallest in their row.
class TileGrid extends StatelessWidget {
  const TileGrid({super.key, required this.columns, required this.children});

  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (var i = 0; i < children.length; i += columns) ...[
          if (i > 0) const SizedBox(height: Space.s),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = i; j < i + columns; j++) ...[
                  if (j > i) const SizedBox(width: Space.s),
                  Expanded(
                      child: j < children.length
                          ? children[j]
                          : const SizedBox.shrink()),
                ],
              ],
            ),
          ),
        ],
      ]);
}

/// A reading. Only tiles that open a sheet carry the arrow.
class Tile extends StatelessWidget {
  const Tile({
    super.key,
    required this.label,
    required this.value,
    this.detail,
    this.glyph,
    this.onTap,
  });

  final String label, value;

  /// A smaller second reading, under the value.
  final String? detail;
  final Widget? glyph;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = Shades.of(context), text = Theme.of(context).textTheme;
    return TileSurface(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 24,
            child: Row(children: [
              if (glyph != null) SizedBox.square(dimension: 22, child: glyph),
              const Spacer(),
              if (onTap != null)
                Icon(Icons.chevron_right_rounded, size: 18, color: c.mid),
            ]),
          ),
          const SizedBox(height: Space.s),
          Text(label, style: text.labelMedium),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                maxLines: 1, softWrap: false, style: text.titleMedium),
          ),
          if (detail != null) Text(detail!, style: text.labelMedium),
        ],
      ),
    );
  }
}

class TileSurface extends StatelessWidget {
  const TileSurface({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(Space.m),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = Shades.of(context);
    return MergeSemantics(
      child: Material(
        color: c.tile,
        borderRadius: Space.tileRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          highlightColor: c.track,
          focusColor: c.track,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Points the way the wind is blowing.
class WindArrow extends StatelessWidget {
  const WindArrow({super.key, required this.fromDegree, this.size = 18});

  final int? fromDegree;
  final double size;

  @override
  Widget build(BuildContext context) {
    final degree = fromDegree;
    if (degree == null) return const SizedBox.shrink();
    return Center(
      child: Transform.rotate(
        // The artwork points north-east.
        angle: (degree + 180 - 45) * pi / 180,
        child: SvgPicture.asset(
          'assets/SVGs/Asset 7navArrow1.svg',
          width: size,
          height: size,
          excludeFromSemantics: true,
          colorFilter:
              ColorFilter.mode(Shades.of(context).ink, BlendMode.srcIn),
        ),
      ),
    );
  }
}

/// Fills up at 11, where the UV scale turns extreme.
class UvRing extends StatelessWidget {
  const UvRing({super.key, required this.uv});

  final double? uv;

  static double fill(double? uv) => ((uv ?? 0).round() / 11).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final c = Shades.of(context);
    return CustomPaint(painter: _RingPainter(fill(uv), c.ink, c.ghost));
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.fill, this.ink, this.track);

  final double fill;
  final Color ink, track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(2.5);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawOval(rect, pen);
    if (fill > 0) {
      canvas.drawArc(rect, -pi / 2, fill * 2 * pi, false, pen..color = ink);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fill != fill || old.ink != ink || old.track != track;
}
