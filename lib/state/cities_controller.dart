import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weathur_app/data/weather_client.dart';
import 'package:weathur_app/data/weather_models.dart';

class City {
  const City({
    required int this.id,
    required this.name,
    required this.region,
    required this.country,
    required this.lat,
    required this.lon,
  });

  const City.here({required this.lat, required this.lon, this.name = ''})
      : id = null,
        region = '',
        country = '';

  factory City.fromPlace(Place p) => City(
      id: p.id!,
      name: p.name,
      region: p.region,
      country: p.country,
      lat: p.lat,
      lon: p.lon);

  factory City.fromJson(Map<String, dynamic> j) {
    final lat = (j['lat'] as num).toDouble(),
        lon = (j['lon'] as num).toDouble();
    final id = j['id'] as int?;
    final name = j['name'] as String;
    if (id == null) return City.here(lat: lat, lon: lon, name: name);
    return City(
        id: id,
        name: name,
        region: j['region'] as String,
        country: j['country'] as String,
        lat: lat,
        lon: lon);
  }

  final int? id;
  final String name, region, country;
  final double lat, lon;

  bool get isHere => id == null;
  String get key => isHere ? 'here' : 'id:$id';
  String get query => placeQuery(id: id, lat: lat, lon: lon);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'region': region,
        'country': country,
        'lat': lat,
        'lon': lon,
      };
}

/// Current location, if used, then up to [max] saved cities.
class CitiesController extends ChangeNotifier {
  CitiesController(this._prefs) {
    try {
      final json = jsonDecode(_prefs.getString(_storeKey) ?? '{}') as Map;
      _cities = [
        for (final c in (json['cities'] as List?) ?? const [])
          City.fromJson((c as Map).cast<String, dynamic>()),
      ];
      _activeKey = json['active'] as String?;
    } catch (_) {
      _cities = [];
      _activeKey = null;
    }
  }

  static const max = 10;
  static const _storeKey = 'cities_v2';

  final SharedPreferences _prefs;
  late List<City> _cities;
  String? _activeKey;
  ({City city, int index, bool wasActive})? _removed;

  /// Completes when the last change is on disk.
  Future<void> saved = Future.value();

  List<City> get cities => List.unmodifiable(_cities);

  City? get active {
    for (final c in _cities) {
      if (c.key == _activeKey) return c;
    }
    return _cities.isEmpty ? null : _cities.first;
  }

  bool get isFull => _cities.where((c) => !c.isHere).length >= max;

  /// Saves and opens [city]. False when there is no room.
  bool add(City city) {
    if (!_cities.any((c) => c.key == city.key)) {
      if (isFull) return false;
      _cities.add(city);
    }
    _activeKey = city.key;
    _changed();
    return true;
  }

  void select(String key) {
    _activeKey = key;
    _changed();
  }

  /// Turns on current location and opens it.
  void setHere(double lat, double lon, {String name = ''}) {
    _putHere(City.here(lat: lat, lon: lon, name: name));
    _activeKey = 'here';
    _changed();
  }

  /// Notes where the phone is now without switching to it.
  void updateHere(double lat, double lon, String name) {
    if (!_cities.any((c) => c.isHere)) return;
    _putHere(City.here(lat: lat, lon: lon, name: name));
    _changed();
  }

  void remove(String key) {
    final index = _cities.indexWhere((c) => c.key == key);
    if (index < 0) return;
    final wasActive = active?.key == key;
    _removed =
        (city: _cities.removeAt(index), index: index, wasActive: wasActive);
    if (wasActive) {
      _activeKey = _cities.isEmpty
          ? null
          : _cities[index < _cities.length ? index : index - 1].key;
    }
    _changed();
  }

  void undoRemove() {
    final r = _removed;
    if (r == null || _cities.any((c) => c.key == r.city.key)) return;
    if (!r.city.isHere && isFull) return;
    _cities.insert(r.index.clamp(0, _cities.length), r.city);
    if (r.wasActive) _activeKey = r.city.key;
    _removed = null;
    _changed();
  }

  /// Moves a saved city to [index] among the saved cities.
  void reorder(String key, int index) {
    final from = _cities.indexWhere((c) => c.key == key && !c.isHere);
    if (from < 0) return;
    final current = active?.key;
    final city = _cities.removeAt(from);
    final first = _cities.any((c) => c.isHere) ? 1 : 0;
    _cities.insert((first + index).clamp(first, _cities.length), city);
    _activeKey = current;
    _changed();
  }

  void _putHere(City here) {
    _cities.removeWhere((c) => c.isHere);
    _cities.insert(0, here);
  }

  void _changed() {
    saved = _prefs.setString(
        _storeKey, jsonEncode({'cities': _cities, 'active': _activeKey}));
    notifyListeners();
  }
}
