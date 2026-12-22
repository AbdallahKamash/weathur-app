import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/data/location_source.dart';
import 'package:weathur_app/data/weather_repository.dart';
import 'package:weathur_app/state/cities_controller.dart';
import 'package:weathur_app/state/settings_controller.dart';
import 'package:weathur_app/state/weather_controller.dart';

/// Everything the screens share.
class AppServices {
  const AppServices({
    required this.settings,
    required this.cities,
    required this.weather,
    required this.repo,
    required this.location,
  });

  final SettingsController settings;
  final CitiesController cities;
  final WeatherController weather;
  final WeatherRepository repo;
  final LocationSource location;

  static AppServices of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ServicesScope>()!.services;
}

class ServicesScope extends InheritedWidget {
  const ServicesScope(
      {super.key, required this.services, required super.child});

  final AppServices services;

  @override
  bool updateShouldNotify(ServicesScope old) => services != old.services;
}
