import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/data/location_source.dart';
import 'package:weathur_app/services.dart';
import 'package:weathur_app/sheets/city_sheet.dart';
import 'package:weathur_app/theme/app_theme.dart';
import 'package:weathur_app/widgets/pill_button.dart';
import 'package:weathur_app/widgets/state_message.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  bool _locating = false;
  String? _notice;

  Future<void> _useLocation() async {
    final app = AppServices.of(context);
    setState(() {
      _locating = true;
      _notice = null;
    });
    final spot = await app.location.locate(ask: true);
    if (!mounted) return;
    if (spot.status == LocationStatus.found) {
      app.cities.setHere(spot.lat!, spot.lon!);
      return;
    }
    setState(() {
      _locating = false;
      _notice = locationText(spot.status);
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final words = Semantics(
      header: true,
      label: 'Welcome To Weather',
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('Welcome\nTo\nWeather',
            textAlign: TextAlign.center,
            style: text.displayLarge!.copyWith(height: 1.15)),
      ),
    );
    final actions = Column(mainAxisSize: MainAxisSize.min, children: [
      words,
      const SizedBox(height: Space.xl),
      PillButton(
        label: _locating ? 'Finding you…' : 'Use my location',
        minWidth: 240,
        onPressed: _locating ? null : _useLocation,
      ),
      const SizedBox(height: Space.m),
      PillButton(
        label: 'Choose a city',
        minWidth: 240,
        onPressed: () => showCitySheet(context),
      ),
      if (_notice != null)
        Padding(
          padding: const EdgeInsets.only(top: Space.l),
          child: Semantics(
            liveRegion: true,
            child: Text(_notice!,
                textAlign: TextAlign.center, style: text.bodyLarge),
          ),
        ),
    ]);
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth > box.maxHeight;
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                  minHeight: box.maxHeight, minWidth: box.maxWidth),
              child: Padding(
                padding: const EdgeInsets.all(Space.xl),
                child: Flex(
                  direction: wide ? Axis.horizontal : Axis.vertical,
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _Artwork(
                        size: (wide ? box.maxHeight * 0.8 : box.maxWidth * 0.78)
                            .clamp(120.0, 420.0)),
                    if (wide) Flexible(child: actions) else actions,
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// The original cloud, with the sun coming out from behind it.
class _Artwork extends StatelessWidget {
  const _Artwork({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Shades.of(context), color = colors.ink;
    final sun = size / 1.55;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Motion.reduced(context)
            ? Duration.zero
            : const Duration(milliseconds: 1200),
        curve: Motion.curve,
        builder: (context, t, _) => SizedBox.square(
          dimension: size,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(
              left: 0,
              top: size * (0.12 - 0.12 * t),
              child: Icon(Icons.cloud, size: size * 0.9, color: color),
            ),
            Positioned(
              left: size * (0.12 + 0.24 * t),
              top: size * (0.16 + 0.2 * t),
              child: DecoratedBox(
                // Cut out of the cloud, so all eight rays can be seen.
                decoration:
                    BoxDecoration(shape: BoxShape.circle, color: colors.paper),
                child: Transform.rotate(
                  angle: (1 - t) * -1.2,
                  child: Icon(Icons.sunny, size: sun, color: color),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
