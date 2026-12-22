import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/data/weather_client.dart';
import 'package:weathur_app/dial/sun_dial.dart';
import 'package:weathur_app/services.dart';
import 'package:weathur_app/sheets/city_sheet.dart';
import 'package:weathur_app/sheets/detail_sheets.dart';
import 'package:weathur_app/sheets/settings_sheet.dart';
import 'package:weathur_app/theme/app_theme.dart';
import 'package:weathur_app/widgets/day_bars.dart';
import 'package:weathur_app/widgets/pill_button.dart';
import 'package:weathur_app/widgets/sky.dart';
import 'package:weathur_app/widgets/state_message.dart';
import 'package:weathur_app/widgets/sun_loader.dart';
import 'package:weathur_app/widgets/tiles.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final AppLifecycleListener _life;
  late final Timer _minute;
  final _scroll = ScrollController();

  AppServices get _app => AppServices.of(context);

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(
      onHide: () => _app.weather.onPause(),
      onShow: () => _app.weather.onResume(),
    );
    _minute = Timer.periodic(
        const Duration(minutes: 1), (_) => _app.weather.tick());
  }

  @override
  void dispose() {
    _life.dispose();
    _minute.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _openDay(int i) {
    _app.weather.selectDay(i);
    if (!_scroll.hasClients) return;
    if (Motion.reduced(context)) {
      _scroll.jumpTo(0);
    } else {
      _scroll.animateTo(0, duration: Motion.turn, curve: Motion.curve);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = _app, weather = app.weather;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([weather, app.cities, app.settings]),
          builder: (context, _) {
            if (!weather.hasHours) {
              return Column(children: [
                const _Header(),
                Expanded(child: _nothingToShow()),
              ]);
            }
            return RefreshIndicator(
              onRefresh: weather.refresh,
              color: Shades.of(context).paper,
              backgroundColor: Shades.of(context).ink,
              child: LayoutBuilder(builder: _content),
            );
          },
        ),
      ),
    );
  }

  Widget _nothingToShow() {
    final weather = _app.weather;
    if (weather.loading) return const SunLoader();
    final failure = weather.failure ?? WeatherFailure.server;
    final missing = failure == WeatherFailure.notFound;
    return StateMessage(
      text: failureText(failure),
      button: missing ? 'Choose a city' : 'Try again',
      onPressed: missing ? () => showCitySheet(context) : weather.refresh,
    );
  }

  Widget _content(BuildContext context, BoxConstraints box) {
    const always = AlwaysScrollableScrollPhysics();
    final bottom = Space.xl + MediaQuery.viewPaddingOf(context).bottom;
    if (box.maxWidth >= 600) {
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: SingleChildScrollView(
            physics: always,
            padding: EdgeInsets.only(bottom: bottom),
            child: Column(children: [
              const _Header(),
              // Leaves room for the header and buttons in landscape.
              _DialArea(maxHeight: max(230, box.maxHeight - 150)),
            ]),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            physics: always,
            controller: _scroll,
            padding: EdgeInsets.fromLTRB(Space.s, Space.l, Space.l, bottom),
            child: _Details(onOpenDay: _openDay),
          ),
        ),
      ]);
    }
    return SingleChildScrollView(
      physics: always,
      controller: _scroll,
      padding: EdgeInsets.only(bottom: bottom),
      child: Column(children: [
        const _Header(),
        const _DialArea(maxHeight: 420),
        const SizedBox(height: Space.xl),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.l),
          child: _Details(onOpenDay: _openDay),
        ),
      ]),
    );
  }
}

String agoText(Duration age) => age.inMinutes < 1
    ? 'just now'
    : age.inMinutes < 60
        ? '${age.inMinutes} min ago'
        : age.inHours < 24
            ? '${age.inHours} h ago'
            : age.inDays == 1
                ? 'yesterday'
                : '${age.inDays} days ago';

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final app = AppServices.of(context), weather = app.weather;
    final city = app.cities.active;
    final text = Theme.of(context).textTheme;
    final name = city == null
        ? ''
        : city.name.isNotEmpty
            ? city.name
            : weather.forecast?.place.name ?? 'Current location';
    final age = weather.age;
    final old = age != null &&
        weather.hasHours &&
        (weather.failure != null || age.inMinutes >= 30);
    final why = switch (weather.failure) {
      null => '',
      WeatherFailure.offline => "You're offline. ",
      _ => "Couldn't refresh. ",
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.s, Space.s),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                button: true,
                hint: 'Change city',
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  highlightColor: Shades.of(context).track,
                  focusColor: Shades.of(context).track,
                  onTap: () => showCitySheet(context),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.s),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (city?.isHere ?? false) ...[
                          const Icon(Icons.near_me_rounded,
                              size: 18, semanticLabel: 'Current location'),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.headlineMedium),
                        ),
                        const Icon(Icons.expand_more_rounded, size: 28),
                      ]),
                    ),
                  ),
                ),
              ),
              if (old)
                Padding(
                  padding: const EdgeInsets.only(left: Space.s),
                  child: Text('${why}Updated ${agoText(age)}',
                      style: text.labelMedium),
                ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Settings',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: () => showSettingsSheet(context),
          icon: const Icon(Icons.tune_rounded, size: 26),
        ),
      ]),
    );
  }
}

class _DialArea extends StatelessWidget {
  const _DialArea({required this.maxHeight});

  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final app = AppServices.of(context), weather = app.weather;
    final now = weather.slot!.reading;
    final last = weather.window.slots.length - 1;
    return Column(children: [
      Stack(children: [
        Positioned.fill(child: Sky(cloud: now.cloud, code: now.code)),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.s),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: SunDial(
              window: weather.window,
              selected: weather.selected,
              units: app.settings.units,
              onSelect: weather.selectHour,
            ),
          ),
        ),
      ]),
      const SizedBox(height: Space.s),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: Space.s,
        runSpacing: Space.s,
        children: [
          PillButton(
            label: 'Earlier',
            onPressed: weather.selected > 0
                ? () => weather.selectHour(weather.selected - 1)
                : null,
          ),
          // Keeps its place while hidden, so the others don't move.
          Visibility(
            visible: !weather.atNow,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: PillButton(label: 'Now', onPressed: weather.backToNow),
          ),
          PillButton(
            label: 'Later',
            onPressed: weather.selected < last
                ? () => weather.selectHour(weather.selected + 1)
                : null,
          ),
        ],
      ),
    ]);
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.onOpenDay});

  final ValueChanged<int> onOpenDay;

  @override
  Widget build(BuildContext context) {
    final app = AppServices.of(context), weather = app.weather;
    final units = app.settings.units;
    final r = weather.slot!.reading, astro = weather.day?.astro;
    final text = Theme.of(context).textTheme;
    void open(DetailKind kind) => showDetailSheet(context, kind);
    return LayoutBuilder(builder: (context, box) {
      final room = box.maxWidth / textScaleOf(context);
      final pair = room >= 260 ? 2 : 1;
      return Column(children: [
        TileGrid(
          columns: room >= 320 ? 4 : pair,
          children: [
            Tile(
              label: 'Feels like',
              value: units.temp(r.feelsC),
              glyph: const Icon(Icons.thermostat_rounded, size: 22),
              onTap: () => open(DetailKind.feels),
            ),
            Tile(
              label: 'Rain',
              value: percent(r.rainChance),
              glyph: const Icon(Icons.water_drop_rounded, size: 20),
              onTap: () => open(DetailKind.rain),
            ),
            Tile(
              label: 'Wind',
              value: units.speed(r.windKph),
              glyph: WindArrow(fromDegree: r.windDegree),
              onTap: () => open(DetailKind.wind),
            ),
            Tile(
              label: 'UV',
              value: plain(r.uv),
              glyph: UvRing(uv: r.uv),
              onTap: () => open(DetailKind.uv),
            ),
          ],
        ),
        const SizedBox(height: Space.xl),
        DayBars(weather: weather, units: units, onOpen: onOpenDay),
        const SizedBox(height: Space.xl),
        TileGrid(columns: pair, children: [
          Tile(
            label: 'Humidity',
            value: percent(r.humidity),
            glyph: const Icon(Icons.opacity_rounded, size: 22),
            onTap: () => open(DetailKind.humidity),
          ),
          Tile(
            label: weather.atNow ? 'Air quality' : 'Air quality, now',
            value: airWord(weather.air?.epa),
            glyph: const Icon(Icons.air_rounded, size: 22),
            onTap: () => open(DetailKind.air),
          ),
        ]),
        const SizedBox(height: Space.s),
        TileSurface(
          onTap: () => open(DetailKind.sun),
          child: Row(children: [
            for (final (label, time) in [
              ('Sunrise', astro?.sunrise),
              ('Sunset', astro?.sunset),
            ])
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: text.labelMedium),
                    const SizedBox(height: 2),
                    Text(clockText(time), style: text.titleMedium),
                  ],
                ),
              ),
            Icon(Icons.chevron_right_rounded,
                size: 18, color: Shades.of(context).mid),
          ]),
        ),
        const SizedBox(height: Space.s),
        TileGrid(columns: pair, children: [
          Tile(
            label: 'Visibility',
            value: units.distance(r.visKm),
            glyph: const Icon(Icons.visibility_rounded, size: 22),
          ),
          Tile(
            label: 'Pressure',
            value: units.pressure(r.pressureMb),
            glyph: const Icon(Icons.speed_rounded, size: 22),
          ),
        ]),
      ]);
    });
  }
}
