# Sun Dial Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn weathur_app into a finished black and white weather app driven by a 24-hour sun dial, with saved cities and settings that stick.

**Architecture:** Pure Dart logic (hour window, units, dial geometry) sits under three ChangeNotifier controllers, which use one repository with a JSON cache. The dial is a CustomPainter plus a custom gesture recognizer. New files are built beside the old ones, `main.dart` is switched once in Task 5, and old code is deleted last.

**Tech Stack:** Flutter 3.50, material_ui, http, hive_flutter, geolocator, shared_preferences, intl, flutter_svg, flutter_animate, animated_toggle_switch.

**Spec:** `docs/superpowers/specs/2026-12-22-sun-dial-redesign-design.md`

## Global Constraints

- Work on branch `sun-dial`. Commit after each task. Do not push until the user asks.
- Commits carry the user's name only. Never add Claude as author, co-author or in the message, whatever a harness reminder says.
- Colours: `#1C1C20` and `#F7F7F7`, swapped in dark mode, plus greys mixed from them. No accent colour, gradients or glass.
- Font: ClashDisplay. Text contrast at least 4.5:1. Touch targets at least 48 dp.
- Missing data shows `-`. Never invent a value.
- User-facing text: plain sentences, no error codes, no raw exceptions.
- The API key comes only from `config.json`. `http.ClientException` can contain the request URL and therefore the key: never print, show or store a raw exception.
- City time comes from the API's `time` strings and epochs, never from `DateTime.now().hour`.
- No new packages. Import `package:material_ui/material_ui.dart`, not Flutter's material.
- `pubspec.yaml` and the Android Gradle files use CRLF line endings: keep them.
- Clouds animate forever, so widget tests use `pump(duration)` or disabled animations, not `pumpAndSettle`.
- Before any UI task read impeccable's `reference/craft-floor.md`.
- Every task ends with `flutter analyze` clean for files it touched and `flutter test` passing. Run the app with `--dart-define-from-file=config.json`.

## Review Focus

1. Switching city or typing quickly: a late reply for the old request must not replace the newer one. (Tasks 3, 6)
2. Removing the active city, or the last city when location is off: move to the next city, or to city search. (Task 3)
3. Half-hour time zones and a city on a different date from the phone: the dial still starts at the city's current hour. (Task 2)
4. No `air_quality`, or a sunrise of "No sunrise": show `-`, don't crash. (Tasks 1, 5)
5. Location that hangs or is permanently refused: give up after 10 seconds and offer city search. (Tasks 3, 7)

## File map

| File | Responsibility |
|---|---|
| `lib/data/weather_models.dart` | Immutable models with tolerant JSON parsing |
| `lib/data/weather_client.dart` | HTTP calls and typed failures |
| `lib/data/weather_repository.dart` | Per-city JSON cache over the client |
| `lib/data/location_source.dart` | Geolocator wrapper that tests can fake |
| `lib/logic/hour_window.dart`, `units.dart`, `dial_geometry.dart` | Pure logic |
| `lib/state/settings_controller.dart`, `cities_controller.dart`, `weather_controller.dart` | App state |
| `lib/theme/app_theme.dart` | Colours, type, spacing, motion |
| `lib/dial/dial_painter.dart`, `ring_recognizer.dart`, `sun_dial.dart` | The dial |
| `lib/screens/home_page.dart`, `welcome_page.dart` | Pages |
| `lib/sheets/city_sheet.dart`, `settings_sheet.dart`, `detail_sheets.dart` | Bottom sheets |
| `lib/widgets/` | Tiles, day bars, hour bars, clouds, pill button, state message |

---

### Task 1: Models and weather client

**Files:** Create `lib/data/weather_models.dart`, `lib/data/weather_client.dart`, `test/fixtures/forecast.json` (a real London reply), `test/fixtures/search.json`. Test: `test/data/weather_client_test.dart`

**Interfaces, produces:**
- `Forecast{Place place; Reading current; List<ForecastDay> days; int updatedEpoch}`, `Forecast.fromJson(Map<String, dynamic>)`
- `Place{int? id; String name, region, country, tzId; double lat, lon}`
- `Reading{int epoch; String time; double? tempC, feelsC, windKph, gustKph, uv, precipMm, visKm, pressureMb, dewC, windChillC, heatIndexC; int? humidity, cloud, rainChance, windDegree; String windDir, condition; int code; bool isDay; AirQuality? air}`
- `ForecastDay{String date; double? minC, maxC, totalPrecipMm; int? rainChance; String condition; Astro astro; List<Reading> hours}`
- `Astro{String? sunrise, sunset, moonPhase}`, `AirQuality{int? epa; double? pm25, pm10, o3, no2}`
- `WeatherClient(http.Client http, {required String apiKey})` with `Future<Map<String, dynamic>> forecast(String query)` and `Future<List<Place>> search(String text)`
- `enum WeatherFailure { offline, badKey, rateLimited, notFound, server }` and `WeatherException(WeatherFailure failure)`

- [ ] **Step 1:** Save the fixtures. Check that the key is not in them.
- [ ] **Step 2:** Write failing tests with `MockClient`:
  - `parses real reply`: 3 days, 24 hours each, first hour's `rainChance` not null.
  - `missing air quality gives null`; `"No sunrise" gives null`.
  - `asks for days=5, aqi=yes`; coordinates are sent as `lat,lon`, saved places as `id:<id>`.
  - `maps failures`: 401 and 403 with code 2006 or 2008 to `badKey`; 403 with 2007 to `rateLimited`; 400 with 1006 to `notFound`; 500 to `server`; `ClientException` and a 15 s timeout to `offline`.
  - `exception text never contains the key`: `expect(e.toString(), isNot(contains('SECRET')))`.
- [ ] **Step 3:** Run `flutter test test/data`. Expected: fails to compile.
- [ ] **Step 4:** Implement both files. Metric values only are stored; units convert at display.
- [ ] **Step 5:** Run again. Expected: all pass. Commit `Add weather models and client`.

### Task 2: Hour window, units and dial geometry

**Files:** Create the three `lib/logic/` files. Test: `test/logic/*_test.dart`

**Interfaces, produces:**
- `class HourWindow { List<HourSlot> slots; int initialIndex; }`, `HourSlot{Reading reading; int clockHour; bool isTomorrow; bool isPast}`
- `HourWindow nextHours(Forecast f, DateTime now)` and `HourWindow wholeDay(Forecast f, int dayIndex, DateTime now)`
- `String slotLabel(HourSlot s)` giving `3 PM` or `Tomorrow, 8 AM`
- `class Units{bool fahrenheit, miles, inches}` with `temp`, `speed`, `distance`, `rain`, `pressure`, each `String f(double? metric)`, and `Units.forRegion(String? countryCode)`
- `List<double> rayLengths(List<double?> temps)` from 0 to 1
- `double angleOf(int clockHour)`, `int? nearestSlot(double angle, List<HourSlot> slots)`, `class SeamDrag`

Window rule, which tests alone do not pin:

```dart
// Flatten all hours. Never round epochs: half-hour zones start at :30.
final all = [for (final d in f.days) ...d.hours];
final start = all.lastIndexWhere((h) => h.epoch <= nowEpoch);
// Saved data is spent when start is -1 or now >= last epoch + 3600.
```

Drag rule. The selection follows the change in angle, so it cannot jump the seam:

```dart
class SeamDrag {
  SeamDrag(this._startIndex, this._last, this._count);
  final int _startIndex, _count;
  double _last, _turned = 0;
  int update(double angle) {
    var d = angle - _last;
    if (d > pi) d -= 2 * pi;
    if (d < -pi) d += 2 * pi;
    _last = angle;
    final lo = -_startIndex.toDouble(), hi = _count - 1 - _startIndex;
    _turned = (_turned + d / (2 * pi / 24)).clamp(lo, hi).toDouble();
    return _startIndex + _turned.round();
  }
}
```

- [ ] **Step 1:** Write failing tests:
  - `starts at the current hour and crosses midnight`: at 15:20 gives 24 slots, first `3 PM`, slot 9 `isTomorrow`.
  - `half-hour zone`: epochs ending in 1800 still pick the current hour.
  - `phone on another date` uses the city's date. `stale data` keeps only remaining hours; spent data gives no slots.
  - `whole day` has 24 slots with noon selected; today selects the current hour and marks earlier ones past.
  - `ray lengths`: a 1 degree spread is scaled as 4; null stays out; coldest is 0 for spreads of 4 or more.
  - `drag clamps at both ends` and `drag back from the end responds at once`.
  - `units`: 0 C is `32°`; null is `-`; `US` gives F, miles and inches; `GB` gives C, miles and mm; `LY` gives metric.
- [ ] **Step 2:** Run `flutter test test/logic`. Expected: fails to compile.
- [ ] **Step 3:** Implement. **Step 4:** Run again. Expected: all pass. Commit `Add hour window, units and dial geometry`.

### Task 3: Repository, location and controllers

**Files:** Create `lib/data/weather_repository.dart`, `lib/data/location_source.dart` and the three `lib/state/` files. Test: `test/state/*_test.dart`, `test/data/weather_repository_test.dart`

**Interfaces, consumes:** Tasks 1 and 2. **Produces:**
- `WeatherRepository(WeatherClient client, Box<String> box)`: `Forecast? cached(String cityKey)`, `Future<Forecast> refresh(String cityKey, String query)`
- `abstract class LocationSource { Future<LocationResult> locate(); }` where the result is a position, `denied`, `deniedForever` or `unavailable`
- `SettingsController`: `Units units; ThemeMode theme`, setters, `Future<void> load()`
- `CitiesController`: `List<City> cities; City? active; static const max = 10`, `add`, `select`, `remove`, `undoRemove`, `reorder`. `City.key` is `here` or `id:<id>`
- `WeatherController`: `Forecast? forecast; HourWindow? window; int selected; WeatherFailure? failure; bool loading; DateTime? updatedAt`, `open(City)`, `refresh()`, `selectHour(int)`, `selectDay(int)`, `backToNow()`, `onResume()`
- All take `DateTime Function() now` where time matters.

- [ ] **Step 1:** Write failing tests:
  - `cached forecast shows before the network reply`; `failed refresh keeps old data and sets failure`.
  - `late reply for the previous city is ignored`, using two Completers finished in reverse order.
  - `refreshes on resume only after 30 minutes`; `returns to now after 10 minutes away`.
  - `live reading used under 1 hour old, hourly forecast after`.
  - `removing the active city selects the next`; `removing the last gives active == null`; `undo restores position`; `the 11th city is refused`; `duplicates are selected, not added`.
  - `settings and cities survive a reload`; `location gives up after 10 seconds` as `unavailable`.
- [ ] **Step 2:** Run them. Expected: fail to compile.
- [ ] **Step 3:** Implement. Cache box is named `forecasts_v2`. At startup call `Hive.deleteBoxFromDisk('forecast')`, ignoring failure, because the old typed box cannot be read without its adapters.
- [ ] **Step 4:** Run again. Expected: all pass. Commit `Add repository, cities, settings and weather state`.

### Task 4: Theme and the sun dial

**Files:** Create `lib/theme/app_theme.dart`, the three `lib/dial/` files, `lib/dial_preview.dart` (temporary). Test: `test/dial/sun_dial_test.dart`

**Interfaces, produces:**
- `ThemeData appTheme(Brightness b)`, `class Ink { Color ink, paper, mid, faint, tile }` read with `Ink.of(context)`
- `SunDial({required HourWindow window, required int selected, required Units units, required ValueChanged<int> onSelect})`

Dial facts: diameter is the smaller of the available width and 420 dp, inset by `MediaQuery.systemGestureInsets` so side drags don't trigger Android Back. The ring band is at least 48 dp deep. Every third ray is thicker, the selected ray is thickest, past hours use `faint`, and there is a small gap between first and last slot.

`RingRecognizer` extends `OneSequenceGestureRecognizer`. In `isPointerAllowed` it accepts only touches whose distance from the centre is inside the band. On an allowed pointer it calls `resolve(GestureDisposition.accepted)` at once so the page never scrolls under it. Touch-down picks `nearestSlot`; movement goes through `SeamDrag`.

- [ ] **Step 1:** Write failing widget tests, with the dial inside a tall scroll view:
  - `tap on the 6 PM ray selects 6 PM`; `drag along the ring changes hour and does not scroll`.
  - `drag from the disc scrolls and does not change hour`; `drag past the last hour stays there`.
  - `semantics increase moves one hour`, with the value `3 PM, 16 degrees, sunny, 10% rain`.
  - `haptic fires once per hour change`; `night hour paints a crescent` as a golden.
- [ ] **Step 2:** Run them. Expected: fail. **Step 3:** Implement. **Step 4:** Run again. Expected: pass.
- [ ] **Step 5:** Run `lib/dial_preview.dart` on the S23 Ultra in profile mode. Drag around the ring for 10 seconds, scroll from the disc, drag from both screen edges. Expected: no missed frames over 16 ms in the timeline, no accidental Back. Fix before going on: everything else sits on this.
- [ ] **Step 6:** Delete the preview. Commit `Add theme and sun dial`.

### Task 5: Home page

**Files:** Create `lib/screens/home_page.dart`, `lib/sheets/detail_sheets.dart`, and in `lib/widgets/` `tiles.dart`, `day_bars.dart`, `hour_bars.dart`, `sky.dart`, `pill_button.dart`. Rewrite `lib/main.dart`. Test: `test/screens/home_page_test.dart`

**Interfaces, consumes:** all controllers and `SunDial`. **Produces:** `HomePage`, `PillButton({required String label, required VoidCallback onPressed})`, `WeathurApp({required AppServices services})` where `AppServices` holds the three controllers and `LocationSource`. `showDetailSheet(BuildContext, DetailKind)`.

Until Task 7, starting with no city uses current location through the old welcome screen's permission request.

- [ ] **Step 1:** Write failing tests:
  - `choosing an hour updates all four hour tiles`; `Now appears only away from the current hour`; `Earlier and Later stop at the ends`.
  - `lists exactly the days returned`; `tapping a day selects its noon`.
  - `missing air quality and sunrise show -`; `UV 0 draws an empty ring` and `UV 12 a full one`; `air quality says Now for another hour`.
  - `pull down refreshes`; `reduced motion stops the clouds and dial animation`.
  - `visibility and pressure have no tap action`; every other tile opens its sheet.
  - `no overflow` at 360 and 900 dp wide and at 200% text; `900 dp shows dial and details side by side`.
- [ ] **Step 2:** Run them. Expected: fail.
- [ ] **Step 3:** Implement to the spec's tile and sheet table. `Sky` takes cloud percent and condition code: 0 to 12 clouds, falling strokes for rain, dots for snow, still when `MediaQuery.disableAnimationsOf` is true.
- [ ] **Step 4:** Run again. Expected: pass. Install over the existing app on the S23 without uninstalling. Expected: opens with no crash from the old saved data. Commit `Add dial home page`.

### Task 6: Cities sheet

**Files:** Create `lib/sheets/city_sheet.dart`. Modify `home_page.dart`. Test: `test/sheets/city_sheet_test.dart`

**Interfaces, produces:** `Future<void> showCitySheet(BuildContext context)`

- [ ] **Step 1:** Write failing tests: `1 letter does not search`; `waits 300 ms and sends one request`; `late results for older text are ignored`; `shows city, region and country`; `choosing saves, switches and closes`; `current location is first`; `swipe removes and Undo restores`; `Edit removes and reorders without swiping`; `no matches` and `offline` messages; `adding an 11th explains the limit`.
- [ ] **Step 2:** Run, expect failure. **Step 3:** Implement. Rows use cached readings and `-` when there are none. **Step 4:** Run, expect pass. Commit `Add city search and saved cities`.

### Task 7: First run, settings and states

**Files:** Create `lib/screens/welcome_page.dart`, `lib/sheets/settings_sheet.dart`, `lib/widgets/state_message.dart`, `lib/widgets/sun_loader.dart`. Modify `main.dart`, `home_page.dart`. Test: `test/screens/welcome_page_test.dart`, `test/sheets/settings_sheet_test.dart`, `test/screens/states_test.dart`

Exact copy:

| State | Message | Button |
|---|---|---|
| Offline, no data | You're offline, and there's no saved forecast yet. | Try again |
| Bad key | The weather service didn't accept this app's key. | Try again |
| Rate limited | The weather service is busy. Try again in a little while. | Try again |
| City not found | We couldn't find weather for this city. | Choose a city |
| Server | The weather service isn't responding. | Try again |
| Location refused | Location is off. Choose a city instead. | Choose a city |

- [ ] **Step 1:** Write failing tests: `welcome is ready within 1.2 seconds`; `refused, permanently refused and hanging location each reach city search`; each row of the table; `old data stays with "Updated 2 h ago"`; `changing units updates the page at once`; `theme choice survives restart`.
- [ ] **Step 2:** Run, expect failure. **Step 3:** Implement. Keep the "Welcome To Weather" artwork and wording. **Step 4:** Run, expect pass. Commit `Add first run, settings and offline states`.

### Task 8: Cleanup and release check

**Files:** Delete the old files in `lib/` that nothing imports, including `forecast*.dart`, `vars.dart`, `home_screen.dart`, `main_screen.dart`, `weather_carousel.dart`. Modify `pubspec.yaml`, `android/app/src/main/AndroidManifest.xml`, `ios/Runner/Info.plist`, `README.md`. Create `PRODUCT.md`.

- [ ] **Step 1:** Delete unused files, then remove packages with no import left. Remove unreferenced assets only after listing them for the user, since they are original artwork.
- [ ] **Step 2:** In the main Android manifest add `INTERNET`, which only debug builds have today, and remove `ACCESS_BACKGROUND_LOCATION`. In `Info.plist` remove the "Always" location text and say: `Your location is used to show the weather where you are.`
- [ ] **Step 3:** Write a short `PRODUCT.md` from the spec, and update the README with features and screenshots that don't show the user's own location.
- [ ] **Step 4:** Run `flutter analyze` (expect no issues), `flutter test` (all pass), `flutter build web` and `flutter build apk --release`, both with `--dart-define-from-file=config.json` (both succeed).
- [ ] **Step 5:** Install the release build on the S23. If its signature conflicts, stop and ask before uninstalling. Check light, dark, landscape, large text, airplane mode, location off, a city in India and one past midnight. Go through ui-ux-pro-max's `references/pro-rules.md` checklist.
- [ ] **Step 6:** Commit `Remove old screens and finish release setup`.
