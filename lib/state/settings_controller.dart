import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weathur_app/logic/units.dart';

class SettingsController extends ChangeNotifier {
  SettingsController(this._prefs, {String? region}) {
    final start = Units.forRegion(region);
    _units = Units(
      fahrenheit: _prefs.getBool('fahrenheit') ?? start.fahrenheit,
      miles: _prefs.getBool('miles') ?? start.miles,
      inches: _prefs.getBool('inches') ?? start.inches,
    );
    _theme = ThemeMode.values.asNameMap()[_prefs.getString('theme')] ??
        ThemeMode.system;
  }

  final SharedPreferences _prefs;
  late Units _units;
  late ThemeMode _theme;

  /// Completes when the last change is on disk.
  Future<void> saved = Future.value();

  Units get units => _units;
  ThemeMode get theme => _theme;

  void setUnits(Units units) {
    _units = units;
    saved = Future.wait([
      _prefs.setBool('fahrenheit', units.fahrenheit),
      _prefs.setBool('miles', units.miles),
      _prefs.setBool('inches', units.inches),
    ]);
    notifyListeners();
  }

  void setTheme(ThemeMode theme) {
    _theme = theme;
    saved = _prefs.setString('theme', theme.name);
    notifyListeners();
  }
}
