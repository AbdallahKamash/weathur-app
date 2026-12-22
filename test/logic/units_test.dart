import 'package:flutter_test/flutter_test.dart';
import 'package:weathur_app/logic/units.dart';

void main() {
  const metric = Units();
  const us = Units(fahrenheit: true, miles: true, inches: true);

  test('metric', () {
    expect(metric.temp(15.6), '16°');
    expect(metric.temp(-0.4), '0°');
    expect(metric.speed(11.5), '12 km/h');
    expect(metric.distance(10), '10 km');
    expect(metric.rain(0.4), '0.4 mm');
    expect(metric.pressure(1012), '1012 mb');
  });

  test('US', () {
    expect(us.temp(0), '32°');
    expect(us.speed(16.09), '10 mph');
    expect(us.distance(10), '6 mi');
    expect(us.rain(25.4), '1.00 in');
    expect(us.pressure(1012), '29.9 in');
  });

  test('missing values show a dash', () {
    for (final f in [us.temp, us.speed, us.distance, us.rain, us.pressure]) {
      expect(f(null), '-');
    }
  });

  test('defaults follow the region', () {
    expect(Units.forRegion('US'), us);
    expect(Units.forRegion('GB'), const Units(miles: true));
    expect(Units.forRegion('LY'), metric);
    expect(Units.forRegion(null), metric);
  });
}
