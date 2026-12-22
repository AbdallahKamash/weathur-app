import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:weathur_app/data/location_source.dart';

class _Platform extends GeolocatorPlatform {
  LocationPermission permission = LocationPermission.whileInUse;
  LocationPermission answer = LocationPermission.whileInUse;
  bool enabled = true, prompted = false;
  Future<Position> Function()? position;

  @override
  Future<bool> isLocationServiceEnabled() async => enabled;
  @override
  Future<LocationPermission> checkPermission() async => permission;
  @override
  Future<LocationPermission> requestPermission() async {
    prompted = true;
    return answer;
  }

  @override
  Future<Position> getCurrentPosition({LocationSettings? locationSettings}) =>
      position!();
}

void main() {
  testWidgets('gives up after 10 seconds', (tester) async {
    final p = _Platform()..position = () => Completer<Position>().future;
    LocationResult? result;
    unawaited(DeviceLocation(p).locate().then((r) => result = r));
    await tester.pump(const Duration(seconds: 9));
    expect(result, isNull);
    await tester.pump(const Duration(seconds: 2));
    expect(result!.status, LocationStatus.unavailable);
  });

  test('never prompts unless asked to', () async {
    final p = _Platform()..permission = LocationPermission.denied;
    expect((await DeviceLocation(p).locate()).status, LocationStatus.denied);
    expect(p.prompted, isFalse);
  });

  test('reports a refusal and a permanent refusal', () async {
    final p = _Platform()
      ..permission = LocationPermission.denied
      ..answer = LocationPermission.denied;
    expect((await DeviceLocation(p).locate(ask: true)).status, LocationStatus.denied);
    expect(p.prompted, isTrue);
    p.answer = LocationPermission.deniedForever;
    expect((await DeviceLocation(p).locate(ask: true)).status,
        LocationStatus.deniedForever);
  });

  test('location switched off on the phone is unavailable', () async {
    final p = _Platform()..enabled = false;
    expect((await DeviceLocation(p).locate(ask: true)).status,
        LocationStatus.unavailable);
  });

  test('platform errors are unavailable, not a crash', () async {
    final p = _Platform()..position = () => Future.error(Exception('x'));
    expect((await DeviceLocation(p).locate()).status, LocationStatus.unavailable);
  });
}
