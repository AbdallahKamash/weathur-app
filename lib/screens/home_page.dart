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
import 'package:weathur_app/widgets/small_dial_bar.dart';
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
  final _dial = GlobalKey();

  AppServices get _app => AppServices.of(context);

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(
      onHide: () => _app.weather.onPause(),
      onShow: () => _app.weather.onResume(),
    );
    _minute =
        Timer.periodic(const Duration(minutes: 1), (_) => _app.weather.tick());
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
    _toTop();
  }

  void _toTop() {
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
      body: ListenableBuilder(
        listenable: Listenable.merge([weather, app.cities, app.settings]),
        builder: (context, _) {
          final slot = weather.slot;
          if (slot == null) {
            return SafeArea(
              bottom: false,
              child: Column(children: [
                _Header(app: _app),
                Expanded(child: _nothingToShow()),
              ]),
            );
          }
          return Stack(children: [
            Positioned.fill(child: Sky(reading: slot.reading)),
            // Scrolls under the status bar, out over the edge of the screen.
            SafeArea(
              top: false,
              bottom: false,
              child: RefreshIndicator(
                edgeOffset: MediaQuery.viewPaddingOf(context).top,
                onRefresh: weather.refresh,
                color: Shades.of(context).paper,
                backgroundColor: Shades.of(context).ink,
                child: LayoutBuilder(builder: _content),
              ),
            ),
            if (MediaQuery.sizeOf(context).width < 600)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SmallDialBar(
                    app: app, scroll: _scroll, dial: _dial, onTap: _toTop),
              ),
          ]);
        },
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
    final edges = MediaQuery.viewPaddingOf(context);
    final top = edges.top, bottom = Space.xl + edges.bottom;
    if (box.maxWidth >= 600) {
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: SingleChildScrollView(
            physics: always,
            padding: EdgeInsets.only(top: top, bottom: bottom),
            child: Column(children: [
              _Header(app: _app),
              // Leaves room for the header and buttons in landscape.
              _DialArea(
                  app: _app, maxHeight: max(230, box.maxHeight - top - 150)),
            ]),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            physics: always,
            controller: _scroll,
            padding:
                EdgeInsets.fromLTRB(Space.s, top + Space.l, Space.l, bottom),
            child: _Details(app: _app, onOpenDay: _openDay),
          ),
        ),
      ]);
    }
    return CustomScrollView(
      physics: always,
      controller: _scroll,
      // The page is short. Screen readers can reach all of it from the top.
      scrollCacheExtent: const ScrollCacheExtent.pixels(4000),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.only(top: top),
          sliver: SliverToBoxAdapter(child: _Header(app: _app)),
        ),
        SliverToBoxAdapter(
            child: _DialArea(app: _app, maxHeight: 420, dialKey: _dial)),
        CoveredTop(height: top + SmallDialBar.heightOf(context)),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(Space.l, Space.xl, Space.l, bottom),
          sliver: SliverToBoxAdapter(
              child: _Details(app: _app, onOpenDay: _openDay)),
        ),
      ],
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

/// What to call the chosen city.
String cityName(AppServices app) {
  final city = app.cities.active;
  if (city == null || city.name.isNotEmpty) return city?.name ?? '';
  return app.weather.forecast?.place.name ?? 'Current location';
}

class _Header extends StatelessWidget {
  // Passed in, so the header is rebuilt whenever the page is.
  const _Header({required this.app});

  final AppServices app;

  @override
  Widget build(BuildContext context) {
    final weather = app.weather;
    final city = app.cities.active;
    final text = Theme.of(context).textTheme;
    final name = cityName(app);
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
  const _DialArea({required this.app, required this.maxHeight, this.dialKey});

  final AppServices app;
  final double maxHeight;
  final Key? dialKey;

  @override
  Widget build(BuildContext context) {
    final weather = app.weather;
    final last = weather.window.slots.length - 1;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.s),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SunDial(
            key: dialKey,
            window: weather.window,
            selected: weather.selected,
            units: app.settings.units,
            onSelect: weather.selectHour,
          ),
        ),
      ),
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
          // Keeps its place while hidden, so the others don't move, unless
          // large text already needs a second line.
          if (!weather.atNow || textScaleOf(context) < 1.3)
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
  const _Details({required this.app, required this.onOpenDay});

  final AppServices app;
  final ValueChanged<int> onOpenDay;

  @override
  Widget build(BuildContext context) {
    final weather = app.weather;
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
              detail: units.rain(r.precipMm),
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
