import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/screens/home_page.dart';
import 'package:weathur_app/screens/welcome_page.dart';
import 'package:weathur_app/services.dart';
import 'package:weathur_app/theme/app_theme.dart';
import 'package:weathur_app/widgets/night_turn.dart';

class WeathurApp extends StatelessWidget {
  const WeathurApp({super.key, required this.services});

  final AppServices services;

  /// On Auto, light for a day hour and dark for a night hour.
  ThemeMode get _mode {
    final chosen = services.settings.theme, slot = services.weather.slot;
    if (chosen != ThemeMode.system || slot == null) return chosen;
    return slot.reading.isDay ? ThemeMode.light : ThemeMode.dark;
  }

  @override
  Widget build(BuildContext context) => ServicesScope(
        services: services,
        child: ListenableBuilder(
          listenable: Listenable.merge([services.settings, services.weather]),
          builder: (context, _) => NightTurn(
            mode: _mode,
            builder: _app,
          ),
        ),
      );

  Widget _app(BuildContext context, ThemeMode mode) => MaterialApp(
        title: 'Weathur',
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        darkTheme: appTheme(Brightness.dark),
        themeMode: mode,
        // NightTurn draws the change.
        themeAnimationStyle: AnimationStyle.noAnimation,
        builder: (context, child) {
          final icons = Theme.of(context).brightness == Brightness.light
              ? Brightness.dark
              : Brightness.light;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: icons,
              statusBarBrightness: Theme.of(context).brightness,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarIconBrightness: icons,
            ),
            child: child!,
          );
        },
        home: ListenableBuilder(
          listenable: services.cities,
          builder: (context, _) => services.cities.active == null
              ? const WelcomePage()
              : const HomePage(),
        ),
      );
}
