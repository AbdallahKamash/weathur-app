import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/services.dart';
import 'package:weathur_app/theme/app_theme.dart';
import 'package:weathur_app/widgets/choice_pill.dart';

Future<void> showSettingsSheet(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _SettingsSheet(),
    );

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context) {
    final settings = AppServices.of(context).settings;
    final text = Theme.of(context).textTheme;
    Widget row(String label, Widget control) => Padding(
          padding: const EdgeInsets.only(top: Space.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: text.titleMedium),
              const SizedBox(height: Space.s),
              control,
            ],
          ),
        );
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final u = settings.units;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(Space.xl, 0, Space.xl,
              Space.xxl + MediaQuery.viewPaddingOf(context).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                  header: true,
                  child: Text('Settings', style: text.headlineMedium)),
              row(
                'Temperature',
                ChoicePill(
                  options: const {false: '°C', true: '°F'},
                  value: u.fahrenheit,
                  onChanged: (v) =>
                      settings.setUnits(u.copyWith(fahrenheit: v)),
                ),
              ),
              row(
                'Wind and distance',
                ChoicePill(
                  options: const {false: 'Kilometres', true: 'Miles'},
                  value: u.miles,
                  onChanged: (v) => settings.setUnits(u.copyWith(miles: v)),
                ),
              ),
              row(
                'Rain and pressure',
                ChoicePill(
                  options: const {false: 'mm and mb', true: 'Inches'},
                  value: u.inches,
                  onChanged: (v) => settings.setUnits(u.copyWith(inches: v)),
                ),
              ),
              row(
                'Theme',
                ChoicePill(
                  options: const {
                    ThemeMode.system: 'Auto',
                    ThemeMode.light: 'Light',
                    ThemeMode.dark: 'Dark',
                  },
                  value: settings.theme,
                  onChanged: settings.setTheme,
                ),
              ),
              const SizedBox(height: Space.s),
              Text('Auto is light for daytime hours and dark at night.',
                  style: text.labelMedium),
            ],
          ),
        );
      },
    );
  }
}
