import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weathur_app/logic/units.dart';
import 'package:weathur_app/state/settings_controller.dart';

void main() {
  test('starts from the region, then remembers choices', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsController(prefs, region: 'US');
    expect(s.units, Units.forRegion('US'));
    expect(s.theme, ThemeMode.system);
    var told = 0;
    s.addListener(() => told++);
    s
      ..setUnits(s.units.copyWith(fahrenheit: false))
      ..setTheme(ThemeMode.dark);
    expect(told, 2);
    await s.saved;
    final again = SettingsController(prefs, region: 'US');
    expect(again.units, const Units(miles: true, inches: true));
    expect(again.theme, ThemeMode.dark);
  });
}
