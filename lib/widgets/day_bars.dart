import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/logic/hour_window.dart';
import 'package:weathur_app/logic/units.dart';
import 'package:weathur_app/state/weather_controller.dart';
import 'package:weathur_app/theme/app_theme.dart';
import 'package:weathur_app/widgets/tiles.dart';

/// Each day's coldest to warmest, all on one scale.
class DayBars extends StatelessWidget {
  const DayBars({
    super.key,
    required this.weather,
    required this.units,
    required this.onOpen,
  });

  final WeatherController weather;
  final Units units;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final f = weather.forecast!, now = weather.now;
    final shown = [
      for (var i = 0; i < f.days.length; i++)
        if ((dayOffsetOf(f, i, now) ?? -1) >= 0) i,
    ];
    final lows = [for (final i in shown) f.days[i].minC].whereType<double>();
    final highs = [for (final i in shown) f.days[i].maxC].whereType<double>();
    final low = lows.isEmpty ? 0.0 : lows.reduce(min);
    final spread = highs.isEmpty ? 1.0 : max(highs.reduce(max) - low, 1.0);
    return Column(children: [
      for (final i in shown) ...[
        if (i != shown.first) const SizedBox(height: Space.s),
        _DayRow(
          name: dayName(f, i, now),
          min: units.temp(f.days[i].minC),
          max: units.temp(f.days[i].maxC),
          from: ((f.days[i].minC ?? low) - low) / spread,
          to: ((f.days[i].maxC ?? low) - low) / spread,
          open: weather.dayIndex == i,
          onTap: () => onOpen(i),
        ),
      ],
    ]);
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.name,
    required this.min,
    required this.max,
    required this.from,
    required this.to,
    required this.open,
    required this.onTap,
  });

  final String name, min, max;
  final double from, to;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Shades.of(context), text = Theme.of(context).textTheme;
    final scale = textScaleOf(context);
    final title = Text(name, maxLines: 1, style: text.titleMedium);
    final bar = Row(children: [
      SizedBox(
        width: 40 * scale,
        child: Text(min,
            textAlign: TextAlign.end,
            style: text.bodyLarge!.copyWith(color: c.mid)),
      ),
      const SizedBox(width: Space.m),
      Expanded(
        child: CustomPaint(
          size: const Size(double.infinity, 10),
          painter: _BarPainter(from, to, c.ink, c.track),
        ),
      ),
      const SizedBox(width: Space.m),
      SizedBox(
          width: 40 * scale,
          child: Text(max,
              style: text.bodyLarge!.copyWith(fontWeight: FontWeight.w600))),
    ]);
    return Semantics(
      button: true,
      selected: open,
      label: '$name, low $min, high $max',
      excludeSemantics: true,
      onTap: onTap,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: Space.tileRadius,
          border: Border.all(
              width: 2, color: open ? c.ink : c.ink.withValues(alpha: 0)),
        ),
        child: TileSurface(
          onTap: onTap,
          padding: const EdgeInsets.symmetric(
              horizontal: Space.l, vertical: Space.l),
          child: LayoutBuilder(
            builder: (context, box) => box.maxWidth / scale < 286
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [title, const SizedBox(height: Space.s), bar])
                : Row(children: [
                    SizedBox(width: 108 * scale, child: title),
                    Expanded(child: bar),
                  ]),
          ),
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  const _BarPainter(this.from, this.to, this.ink, this.track);

  final double from, to;
  final Color ink, track;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.height / 2, run = size.width - size.height;
    final pen = Paint()
      ..strokeWidth = size.height
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(Offset(r, r), Offset(r + run, r), pen..color = track)
      ..drawLine(
          Offset(r + run * from, r), Offset(r + run * to, r), pen..color = ink);
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.from != from || old.to != to || old.ink != ink || old.track != track;
}
