import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/screens/home_page.dart';
import 'package:weathur_app/screens/welcome_page.dart';
import 'package:weathur_app/services.dart';
import 'package:weathur_app/theme/app_theme.dart';

class WeathurApp extends StatelessWidget {
  const WeathurApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) => ServicesScope(
        services: services,
        child: ListenableBuilder(
          listenable: services.settings,
          builder: (context, _) => MaterialApp(
            title: 'Weathur',
            debugShowCheckedModeBanner: false,
            theme: appTheme(Brightness.light),
            darkTheme: appTheme(Brightness.dark),
            themeMode: services.settings.theme,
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
          ),
        ),
      );
}
