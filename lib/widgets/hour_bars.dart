import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/logic/hour_window.dart';
import 'package:weathur_app/theme/app_theme.dart';

/// One bar for each hour on the dial. Tap a bar to select its hour.
class HourBars extends StatelessWidget {
  const HourBars({
    super.key,
    required this.title,
    required this.slots,
    required this.values,
    required this.selected,
    required this.format,
    required this.onSelect,
    this.top,
  });

  final String title;
  final List<HourSlot> slots;
  final List<double?> values;
  final int selected;
  final String Function(double?) format;
  final ValueChanged<int> onSelect;

  /// Value at full height. Without it, the highest hour fills the chart.
  final double? top;

  static String _when(HourSlot s) => switch (s.dayOffset) {
        0 => 'at ${hourLabel(s.clockHour)}',
        1 => 'tomorrow at ${hourLabel(s.clockHour)}',
        _ => 'on ${s.dayLabel} at ${hourLabel(s.clockHour)}',
      };

  @override
  Widget build(BuildContext context) {
    final c = Shades.of(context), text = Theme.of(context).textTheme;
    final known = values.whereType<double>();
    final peak = known.isEmpty ? null : known.reduce(max);
    final at = peak == null ? null : slots[values.indexOf(peak)];
    final summary = peak == null
        ? 'No hourly data'
        : peak == 0
            ? 'Stays at ${format(0)}'
            : 'Highest ${format(peak)} ${_when(at!)}';
    return Semantics(
      label: '$title. $summary',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.titleMedium),
          const SizedBox(height: 2),
          Text(summary, style: text.labelMedium),
          const SizedBox(height: Space.m),
          LayoutBuilder(
            builder: (context, box) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => onSelect(
                  (d.localPosition.dx / box.maxWidth * slots.length)
                      .floor()
                      .clamp(0, slots.length - 1)),
              child: CustomPaint(
                size: Size(box.maxWidth, 96),
                painter: _BarsPainter(values, max(top ?? peak ?? 1, 0.001),
                    selected, c.ink, c.faint),
              ),
            ),
          ),
          const SizedBox(height: Space.xs),
          Row(children: [
            for (var i = 0; i < slots.length; i += 6)
              Expanded(
                flex: min(6, slots.length - i),
                child: Text(hourLabel(slots[i].clockHour),
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    softWrap: false,
                    style: text.labelMedium),
              ),
          ]),
        ],
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  const _BarsPainter(this.values, this.top, this.selected, this.ink, this.rest);

  final List<double?> values;
  final double top;
  final int selected;
  final Color ink, rest;

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / values.length, width = step * 0.62;
    for (final (i, v) in values.indexed) {
      if (v == null) continue;
      final h = max(size.height * (v / top).clamp(0.0, 1.0), 3.0);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(i * step, size.height - h, width, h),
          topLeft: Radius.circular(width / 2),
          topRight: Radius.circular(width / 2),
        ),
        Paint()..color = i == selected ? ink : rest,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) => true;
}
