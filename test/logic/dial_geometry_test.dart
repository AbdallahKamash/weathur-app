import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:weathur_app/logic/dial_geometry.dart';
import 'package:weathur_app/logic/hour_window.dart';

import '../support/sample_forecast.dart';

void main() {
  const step = 2 * pi / 24;

  test('midnight is at the top and noon at the bottom', () {
    expect(angleOf(0), 0);
    expect(angleOf(12), closeTo(pi, 1e-9));
    expect(touchAngle(0, -10), closeTo(0, 1e-9));
    expect(touchAngle(10, 0), closeTo(pi / 2, 1e-9));
    expect(touchAngle(-10, 0), closeTo(3 * pi / 2, 1e-9));
  });

  test('ray lengths run from the coldest to the warmest hour', () {
    expect(rayLengths([10, 15, 20]), [0, 0.5, 1]);
  });

  test('small changes are not exaggerated', () {
    expect(rayLengths([10, 11]), [0, 0.25]);
  });

  test('hours without data have no length', () {
    expect(rayLengths([null, 10, 14]), [null, 0, 1]);
    expect(rayLengths([null, null]), [null, null]);
  });

  test('a touch picks the nearest hour, across midnight too', () {
    final slots =
        nextHours(sampleForecast(), DateTime.utc(2026, 12, 22, 15, 20)).slots;
    expect(nearestSlot(angleOf(18) + 0.05, slots), 3);
    expect(nearestSlot(2 * pi - 0.02, slots), 9);
  });

  test('a touch where there is no data picks nothing', () {
    final slots =
        nextHours(sampleForecast(), DateTime.utc(2026, 12, 24, 20, 30)).slots;
    expect(nearestSlot(angleOf(9), slots), isNull);
  });

  test('drag follows the finger across midnight', () {
    final d = SeamDrag(7, angleOf(22), 24);
    expect(d.update(angleOf(23)), 8);
    expect(d.update(angleOf(0)), 9);
    expect(d.update(angleOf(1)), 10);
  });

  test('drag clamps at both ends and does not wrap', () {
    final end = SeamDrag(22, 0, 24);
    expect(end.update(step), 23);
    expect(end.update(step * 2), 23);
    expect(end.update(step * 5), 23);
    final start = SeamDrag(1, step * 5, 24);
    expect(start.update(step * 4), 0);
    expect(start.update(step * 1), 0);
  });

  test('drag back from the end responds at once', () {
    final d = SeamDrag(23, 0, 24);
    d.update(step * 6);
    expect(d.update(step * 5), 22);
  });
}
