import 'package:geolocator/geolocator.dart';

enum LocationStatus { found, denied, deniedForever, unavailable }

class LocationResult {
  const LocationResult.at(double this.lat, double this.lon)
      : status = LocationStatus.found;
  const LocationResult.failed(this.status)
      : lat = null,
        lon = null;

  final LocationStatus status;
  final double? lat, lon;
}

abstract interface class LocationSource {
  /// Shows the permission prompt only when [ask] is true.
  Future<LocationResult> locate({bool ask = false});
}

class DeviceLocation implements LocationSource {
  DeviceLocation([GeolocatorPlatform? platform])
      : _platform = platform ?? GeolocatorPlatform.instance;

  static const _timeout = Duration(seconds: 10);

  final GeolocatorPlatform _platform;

  @override
  Future<LocationResult> locate({bool ask = false}) async {
    try {
      if (!await _platform.isLocationServiceEnabled()) {
        return const LocationResult.failed(LocationStatus.unavailable);
      }
      var permission = await _platform.checkPermission();
      if (permission == LocationPermission.denied && ask) {
        permission = await _platform.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return const LocationResult.failed(LocationStatus.denied);
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult.failed(LocationStatus.deniedForever);
      }
      // City-level accuracy is plenty for weather, and quicker indoors.
      final p = await _platform
          .getCurrentPosition(
              locationSettings:
                  const LocationSettings(accuracy: LocationAccuracy.low))
          .timeout(_timeout);
      return LocationResult.at(p.latitude, p.longitude);
    } catch (_) {
      return const LocationResult.failed(LocationStatus.unavailable);
    }
  }
}
