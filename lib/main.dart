import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/config.dart';
import 'package:weathur_app/forecast.dart' as fc;
import 'package:weathur_app/main_screen.dart';
import 'package:weathur_app/welcome_screen.dart';
import 'package:hive_flutter/adapters.dart';
import 'vars.dart';

Future<void> main() async {
  assert(
    weatherApiKey.isNotEmpty,
    'WEATHER_API_KEY is missing. Run with --dart-define-from-file=config.json',
  );
  await Hive.initFlutter();
  Hive.registerAdapter(fc.ForecastAdapter());
  Hive.registerAdapter(fc.CurrentAdapter());
  Hive.registerAdapter(fc.CurrentConditionAdapter());
  Hive.registerAdapter(fc.ForecastClassAdapter());
  Hive.registerAdapter(fc.ForecastdayAdapter());
  Hive.registerAdapter(fc.AstroAdapter());
  Hive.registerAdapter(fc.DayAdapter());
  Hive.registerAdapter(fc.DayConditionAdapter());
  Hive.registerAdapter(fc.HourAdapter());
  Hive.registerAdapter(fc.LocationAdapter());
  WidgetsFlutterBinding.ensureInitialized();
  forecastBox = await Hive.openBox<fc.Forecast>('forecast');
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    fss = forecastBox.get('forecast');
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'ClashDisplay', useMaterial3: true),
      home: (fss != null) ? const MainScreen() :  const WelcomeScreen(),
    );
  }
}
