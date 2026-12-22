import 'dart:math';

import 'package:weathur_app/logic/hour_window.dart';

const hourAngle = 2 * pi / 24;

/// Clockwise from midnight at the top, in radians.
double angleOf(int clockHour) => clockHour * hourAngle;

/// Angle of a touch at [dx], [dy] from the dial's centre.
double touchAngle(double dx, double dy) =>
    (atan2(dy, dx) + pi / 2 + 2 * pi) % (2 * pi);

/// 0 for the coldest hour and 1 for the warmest. A spread under 4 degrees is
/// drawn as 4, so a steady day doesn't look dramatic.
List<double?> rayLengths(List<double?> temps) {
  final known = temps.whereType<double>();
  if (known.isEmpty) return temps;
  final low = known.reduce(min);
  final spread = max(known.reduce(max) - low, 4);
  return [for (final t in temps) t == null ? null : (t - low) / spread];
}

/// The slot whose hour is nearest to [angle], or null if that hour has no data.
int? nearestSlot(double angle, List<HourSlot> slots) {
  final hour = (angle / hourAngle).round() % 24;
  final i = slots.indexWhere((s) => s.clockHour == hour);
  return i < 0 ? null : i;
}

/// Follows a drag by how far it has turned, so the selection stops at the first
/// and last hour instead of jumping a day across the seam between them.
class SeamDrag {
  SeamDrag(this._startIndex, this._last, this._count);

  final int _startIndex, _count;
  double _last, _turned = 0;

  int update(double angle) {
    var d = angle - _last;
    if (d > pi) d -= 2 * pi;
    if (d < -pi) d += 2 * pi;
    _last = angle;
    _turned = (_turned + d / hourAngle)
        .clamp(-_startIndex.toDouble(), (_count - 1 - _startIndex).toDouble());
    return _startIndex + _turned.round();
  }
}
