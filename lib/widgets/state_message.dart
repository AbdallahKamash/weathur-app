import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/data/location_source.dart';
import 'package:weathur_app/data/weather_client.dart';
import 'package:weathur_app/theme/app_theme.dart';
import 'package:weathur_app/widgets/pill_button.dart';

String failureText(WeatherFailure f) => switch (f) {
      WeatherFailure.offline =>
        "You're offline, and there's no saved forecast yet.",
      WeatherFailure.badKey =>
        "The weather service didn't accept this app's key.",
      WeatherFailure.rateLimited =>
        'The weather service is busy. Try again in a little while.',
      WeatherFailure.notFound => "We couldn't find weather for this city.",
      WeatherFailure.server => "The weather service isn't responding.",
    };

String locationText(LocationStatus s) => switch (s) {
      LocationStatus.found => '',
      LocationStatus.denied => 'Location is off. Choose a city instead.',
      LocationStatus.deniedForever =>
        "Location is off for this app. Turn it on in your phone's settings, or choose a city.",
      LocationStatus.unavailable =>
        "We couldn't tell where you are. Choose a city instead.",
    };

class StateMessage extends StatelessWidget {
  const StateMessage({
    super.key,
    required this.text,
    required this.button,
    required this.onPressed,
  });

  final String text, button;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(Space.xxl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Semantics(
                liveRegion: true,
                child: Text(text,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge),
              ),
              const SizedBox(height: Space.xl),
              PillButton(label: button, onPressed: onPressed, minWidth: 160),
            ]),
          ),
        ),
      );
}
