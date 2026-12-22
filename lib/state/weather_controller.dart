import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:weathur_app/data/location_source.dart';
import 'package:weathur_app/data/weather_client.dart';
import 'package:weathur_app/data/weather_models.dart';
import 'package:weathur_app/data/weather_repository.dart';
import 'package:weathur_app/logic/hour_window.dart';
import 'package:weathur_app/state/cities_controller.dart';

/// Weather for the active city, and which hour of it is being looked at.
class WeatherController extends ChangeNotifier {
  WeatherController({
    required WeatherRepository repo,
    required CitiesController cities,
    required LocationSource location,
    required DateTime Function() now,
  })  : _repo = repo,
        _cities = cities,
        _location = location,
        _now = now {
    _cities.addListener(_followCity);
    _followCity();
  }

  static const _staleAfter = Duration(minutes: 30);
  static const _forgetHourAfter = Duration(minutes: 10);
  static const _airExpires = Duration(hours: 3);

  final WeatherRepository _repo;
  final CitiesController _cities;
  final LocationSource _location;
  final DateTime Function() _now;

  String? _cityKey;
  int _request = 0;
  DateTime? _pausedAt;
  SavedForecast? _saved;
  HourWindow _window = HourWindow.empty;
  int _selected = 0;
  int? _dayIndex;

  WeatherFailure? failure;
  bool loading = false;

  Forecast? get forecast => _saved?.forecast;
  DateTime? get updatedAt => _saved?.fetchedAt;
  Duration? get age => updatedAt == null ? null : _now().difference(updatedAt!);
  DateTime get now => _now();

  HourWindow get window => _window;
  bool get hasHours => _window.slots.isNotEmpty;
  int get selected => _selected;
  HourSlot? get slot => hasHours ? _window.slots[_selected] : null;

  /// The day the selected hour belongs to.
  ForecastDay? get day {
    final f = forecast, s = slot;
    if (f == null || s == null) return null;
    for (var i = 0; i < f.days.length; i++) {
      if (dayOffsetOf(f, i, _now()) == s.dayOffset) return f.days[i];
    }
    return null;
  }

  /// Only ever known for the moment of the reading, so it expires.
  AirQuality? get air {
    final f = forecast;
    if (f == null) return null;
    final read = DateTime.fromMillisecondsSinceEpoch(f.updatedEpoch * 1000);
    return _now().difference(read) < _airExpires ? f.current.air : null;
  }

  /// The day opened from the list, or null while the dial shows the next hours.
  int? get dayIndex => _dayIndex;
  bool get atNow => _dayIndex == null && _selected == 0;

  void selectHour(int index) {
    if (index == _selected || index < 0 || index >= _window.slots.length) {
      return;
    }
    _selected = index;
    notifyListeners();
  }

  void selectDay(int index) {
    final f = forecast;
    if (f == null) return;
    _dayIndex = index;
    _window = wholeDay(f, index, _now());
    _selected = _window.initialIndex;
    notifyListeners();
  }

  void backToNow() {
    _showNow();
    notifyListeners();
  }

  /// Call every minute or so: moves the dial on when a new hour starts.
  void tick() {
    if (forecast == null) return;
    _rebuild();
    notifyListeners();
  }

  void onPause() => _pausedAt = _now();

  void onResume() {
    final paused = _pausedAt;
    _pausedAt = null;
    if (paused != null && _now().difference(paused) >= _forgetHourAfter) {
      _showNow();
    } else {
      _rebuild();
    }
    notifyListeners();
    if (_isStale && !loading) unawaited(refresh());
  }

  Future<void> refresh() async {
    final city = _cities.active;
    if (city == null) return;
    final request = ++_request;
    loading = true;
    failure = null;
    notifyListeners();
    try {
      var query = city.query;
      LocationResult? spot;
      if (city.isHere) {
        spot = await _location.locate();
        if (request != _request) return;
        if (spot.status == LocationStatus.found) {
          query = placeQuery(lat: spot.lat!, lon: spot.lon!);
        }
      }
      final result = await _repo.refresh(city.key, query);
      if (request != _request) return;
      _saved = result;
      _rebuild();
      if (city.isHere) {
        _cities.updateHere(spot?.lat ?? city.lat, spot?.lon ?? city.lon,
            result.forecast.place.name);
      }
    } on WeatherException catch (e) {
      if (request != _request) return;
      failure = e.failure;
    } catch (_) {
      // Never leave the page loading, whatever went wrong.
      if (request != _request) return;
      failure = WeatherFailure.server;
    }
    loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _request++;
    _cities.removeListener(_followCity);
    super.dispose();
  }

  bool get _isStale => age == null || age! > _staleAfter;

  void _followCity() {
    final key = _cities.active?.key;
    if (key == _cityKey) return;
    _cityKey = key;
    _request++; // Whatever is on its way belongs to the old city.
    loading = false;
    failure = null;
    _saved = key == null ? null : _repo.cached(key);
    _showNow();
    notifyListeners();
    if (key != null && _isStale) unawaited(refresh());
  }

  void _showNow() {
    _dayIndex = null;
    _selected = 0;
    final f = forecast;
    _window = f == null ? HourWindow.empty : nextHours(f, _now());
  }

  /// Recomputes the hours, staying on the hour being looked at if it is still
  /// there.
  void _rebuild() {
    final f = forecast;
    if (f == null || atNow) return _showNow();
    final keep = slot;
    final day = _dayIndex;
    if (day != null && day >= f.days.length) return _showNow();
    _window = day == null ? nextHours(f, _now()) : wholeDay(f, day, _now());
    final i = keep == null
        ? -1
        : _window.slots.indexWhere((s) =>
            s.clockHour == keep.clockHour && s.dayOffset == keep.dayOffset);
    if (i < 0) return _showNow();
    _selected = i;
  }
}
