import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/data/location_source.dart';
import 'package:weathur_app/data/weather_client.dart';
import 'package:weathur_app/data/weather_models.dart';
import 'package:weathur_app/logic/hour_window.dart';
import 'package:weathur_app/services.dart';
import 'package:weathur_app/state/cities_controller.dart';
import 'package:weathur_app/theme/app_theme.dart';
import 'package:weathur_app/widgets/pill_button.dart';
import 'package:weathur_app/widgets/state_message.dart';

Future<void> showCitySheet(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _CitySheet(),
    );

String regionText(String region, String country) =>
    [region, country].where((s) => s.isNotEmpty).join(', ');

class _CitySheet extends StatefulWidget {
  const _CitySheet();

  @override
  State<_CitySheet> createState() => _CitySheetState();
}

class _CitySheetState extends State<_CitySheet> {
  final _field = TextEditingController();
  Timer? _pause;
  int _request = 0;

  /// Null until the current text has been answered.
  List<Place>? _results;
  String? _notice, _removed;
  bool _editing = false, _locating = false;

  AppServices get _app => AppServices.of(context);
  bool get _searching => _field.text.trim().length >= 2;

  @override
  void dispose() {
    _pause?.cancel();
    _field.dispose();
    super.dispose();
  }

  void _typed(String _) {
    _pause?.cancel();
    _request++; // Any reply still on its way is for older text.
    setState(() {
      _results = null;
      _notice = null;
      _removed = null;
      _editing = false;
    });
    if (_searching) {
      _pause = Timer(const Duration(milliseconds: 300), _search);
    }
  }

  Future<void> _search() async {
    final request = ++_request;
    final text = _field.text.trim();
    try {
      final found = await _app.repo.search(text);
      if (!mounted || request != _request) return;
      setState(() {
        _results = [
          for (final p in found)
            if (p.id != null) p
        ];
        _notice = _results!.isEmpty ? 'No places match "$text".' : null;
      });
    } on WeatherException catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        _results = [];
        _notice = e.failure == WeatherFailure.offline
            ? "You're offline. Connect to search for a city."
            : failureText(e.failure);
      });
    }
  }

  void _choose(Place p) {
    if (_app.cities.add(City.fromPlace(p))) {
      Navigator.pop(context);
    } else {
      setState(() => _notice =
          'You can save up to ${CitiesController.max} cities. Remove one to add another.');
    }
  }

  Future<void> _useLocation() async {
    if (_locating) return;
    setState(() {
      _locating = true;
      _notice = null;
    });
    final spot = await _app.location.locate(ask: true);
    if (!mounted) return;
    if (spot.status == LocationStatus.found) {
      _app.cities.setHere(spot.lat!, spot.lon!);
      Navigator.pop(context);
      return;
    }
    setState(() {
      _locating = false;
      _notice = locationText(spot.status);
    });
  }

  void _remove(City c) {
    _app.cities.remove(c.key);
    setState(() => _removed = c.isHere ? 'Current location' : c.name);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final cities = _app.cities;
    return ListenableBuilder(
      listenable: Listenable.merge([cities, _app.weather]),
      builder: (context, _) {
        final all = cities.cities;
        final here = all.where((c) => c.isHere).firstOrNull;
        final saved = all.where((c) => !c.isHere).toList();
        return Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.86,
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.xl),
                  sliver: SliverList.list(children: [
                    Row(children: [
                      Expanded(
                        child: Semantics(
                            header: true,
                            child: Text('Cities', style: text.headlineMedium)),
                      ),
                      if (!_searching && (all.isNotEmpty || _editing))
                        PillButton(
                          label: _editing ? 'Done' : 'Edit',
                          onPressed: () => setState(() => _editing = !_editing),
                        ),
                    ]),
                    const SizedBox(height: Space.l),
                    _SearchField(controller: _field, onChanged: _typed),
                    const SizedBox(height: Space.m),
                    if (_notice != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: Space.m),
                        child: Semantics(
                            liveRegion: true,
                            child: Text(_notice!, style: text.bodyLarge)),
                      ),
                    if (_removed != null && !_searching)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: Space.s),
                        child: Row(children: [
                          Expanded(
                            child: Semantics(
                                liveRegion: true,
                                child: Text('Removed $_removed',
                                    style: text.bodyLarge)),
                          ),
                          PillButton(
                            label: 'Undo',
                            onPressed: () {
                              cities.undoRemove();
                              setState(() => _removed = null);
                            },
                          ),
                        ]),
                      ),
                    if (_searching) ...[
                      if (_results == null)
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(vertical: Space.m),
                          child: Text('Searching…', style: text.bodyLarge),
                        ),
                      for (final p in _results ?? const <Place>[])
                        _Row(
                          title: p.name,
                          subtitle: regionText(p.region, p.country),
                          onTap: () => _choose(p),
                        ),
                    ] else if (here != null)
                      _cityRow(here)
                    else if (!_editing)
                      _Row(
                        leading: const Icon(Icons.near_me_rounded, size: 22),
                        title: _locating ? 'Finding you…' : 'Use my location',
                        subtitle: '',
                        onTap: _useLocation,
                      ),
                  ]),
                ),
                if (!_searching)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.xl),
                    sliver: _editing
                        ? SliverReorderableList(
                            itemCount: saved.length,
                            onReorderItem: (from, to) =>
                                cities.reorder(saved[from].key, to),
                            itemBuilder: (context, i) => KeyedSubtree(
                              key: ValueKey(saved[i].key),
                              child: _cityRow(saved[i], index: i),
                            ),
                          )
                        : SliverList.builder(
                            itemCount: saved.length,
                            itemBuilder: (context, i) => _cityRow(saved[i]),
                          ),
                  ),
                SliverToBoxAdapter(
                  child: SizedBox(
                      height:
                          Space.xl + MediaQuery.viewPaddingOf(context).bottom),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _cityRow(City c, {int? index}) {
    final cities = _app.cities, colors = Shades.of(context);
    final name = c.isHere ? 'Current location' : c.name;
    final data = _app.repo.cached(c.key)?.forecast;
    final slots = data == null
        ? const <HourSlot>[]
        : nextHours(data, _app.weather.now).slots;
    final now = slots.isEmpty ? null : slots.first.reading;
    final row = _Row(
      leading: c.isHere ? const Icon(Icons.near_me_rounded, size: 22) : null,
      title: name,
      subtitle: c.isHere ? c.name : regionText(c.region, c.country),
      selected: cities.active?.key == c.key,
      trailing: _editing
          ? Row(mainAxisSize: MainAxisSize.min, children: [
              if (index != null && index > 0)
                IconButton(
                  tooltip: 'Move $name up',
                  onPressed: () => cities.reorder(c.key, index - 1),
                  icon: const Icon(Icons.arrow_upward_rounded),
                ),
              IconButton(
                tooltip: 'Remove $name',
                onPressed: () => _remove(c),
                icon: const Icon(Icons.close_rounded),
              ),
              if (index != null)
                ReorderableDragStartListener(
                  index: index,
                  child: const SizedBox.square(
                      dimension: 48,
                      child: ExcludeSemantics(
                          child: Icon(Icons.drag_handle_rounded))),
                ),
            ])
          : _Reading(
              temp: _app.settings.units.temp(now?.tempC),
              condition: now?.condition ?? ''),
      onTap: _editing
          ? null
          : () {
              cities.select(c.key);
              Navigator.pop(context);
            },
    );
    if (_editing) return row;
    return Dismissible(
      key: ValueKey(c.key),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _remove(c),
      background: Container(
        margin: const EdgeInsets.only(bottom: Space.s),
        padding: const EdgeInsets.symmetric(horizontal: Space.xl),
        alignment: Alignment.centerRight,
        decoration:
            BoxDecoration(color: colors.ink, borderRadius: Space.tileRadius),
        child: Text('Remove',
            style: Theme.of(context)
                .textTheme
                .labelLarge!
                .copyWith(color: colors.paper)),
      ),
      child: row,
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = Shades.of(context), text = Theme.of(context).textTheme;
    OutlineInputBorder border(double width) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(30),
        borderSide: BorderSide(color: c.ink, width: width));
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: text.bodyLarge,
      textInputAction: TextInputAction.search,
      autocorrect: false,
      decoration: InputDecoration(
        labelText: 'Search for a city',
        labelStyle: text.bodyLarge!.copyWith(color: c.mid),
        floatingLabelStyle: text.bodyLarge,
        prefixIcon: Icon(Icons.search_rounded, color: c.ink),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
                icon: const Icon(Icons.close_rounded),
              ),
        enabledBorder: border(2),
        focusedBorder: border(3),
      ),
    );
  }
}

class _Reading extends StatelessWidget {
  const _Reading({required this.temp, required this.condition});

  final String temp, condition;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 130),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(temp, style: text.titleLarge),
          if (condition.isNotEmpty)
            Text(condition,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.labelMedium),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.subtitle,
    this.leading,
    this.trailing,
    this.selected = false,
    this.onTap,
  });

  final String title, subtitle;
  final Widget? leading, trailing;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = Shades.of(context), text = Theme.of(context).textTheme;
    return Semantics(
      button: onTap != null,
      selected: selected,
      child: Padding(
        padding: const EdgeInsets.only(bottom: Space.s),
        child: Material(
          color: c.tile,
          shape: RoundedRectangleBorder(
            borderRadius: Space.tileRadius,
            side:
                selected ? BorderSide(color: c.ink, width: 2) : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            highlightColor: c.track,
            focusColor: c.track,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: Space.l, vertical: Space.s),
                child: Row(children: [
                  if (leading != null) ...[
                    leading!,
                    const SizedBox(width: Space.m),
                  ],
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: text.titleMedium),
                        if (subtitle.isNotEmpty)
                          Text(subtitle, style: text.labelMedium),
                      ],
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: Space.s),
                    trailing!,
                  ],
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
