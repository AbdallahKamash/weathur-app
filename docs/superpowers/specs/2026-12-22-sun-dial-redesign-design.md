# Sun dial redesign

Status: approved 2026-12-22

## Why

weathur-app has a striking look but is unfinished: placeholder tiles, dead
buttons, wrong readings and settings that reset. The owner asked to "redesign
the app in the same style but better" and "make it more functional", then chose
"finish and add cities" and the "sun dial" layout.

Assumed, not confirmed: it is both a portfolio piece and an app for daily use.

## Goals

- The sun becomes the control: drag around it to see any of the next 24 hours.
- Every tile shows real, correct data, and the main ones open useful detail.
- Search, save and switch between cities, with or without location access.
- Settings persist, apply everywhere and can be changed at any time.
- Works offline with the last forecast, clearly marked as old.

## Non-goals

Rain alerts, notifications, home screen widgets, accounts, maps, a new weather
provider, Arabic translation, app store release.

## Anti-goals

- Looking like a stock weather app: no gradients, glass or coloured icons.
- A dial that is pretty but slower to read than a list.
- Showing a made-up value. Missing data shows a dash.

## Keep

Black #1C1C20 and off-white #F7F7F7, swapped in dark mode; Clash Display; the
giant eight-ray sun, on the welcome and loading
screens and inside the dial (see Dial rules); drifting clouds; rounded tiles; outlined
pill buttons that fill when pressed. No accent colour.

## Main screen

One vertical scroll, top to bottom:

    [ Al Labbah v ]              [settings]
               \  |  /
            --  3 PM   --      24 rays, one per hour
            --   16°   --      longer ray = warmer hour
            --  Sunny  --
               /  |  \
          [Earlier] [Now] [Later]  Now shows for another hour
    [Feels 14°] [Rain 10%] [Wind 12] [UV 3]
    [ Today    9° ====------ 19° ]
    [ Tomorrow 8° ===------- 17° ]
    [ Thu     10° =====----- 21° ]
    [Humidity] [Air quality] [Sunrise and sunset] ...

### Dial rules

- A 24-hour clock face: midnight at the top, noon at the bottom, clockwise.
- By default it covers the current hour and the 23 after it, in the city's own
  time. Hours past midnight belong to tomorrow and are labelled "Tomorrow, 8 AM".
- Ray length runs from the coldest to the warmest hour shown. A spread under 4
  degrees C is drawn as if it were 4, so small changes don't look dramatic.
- Every third ray (midnight, 3 AM, 6 AM and so on) is thicker, so the dial still
  reads as the original eight-ray sun and the hours are easy to count. Length
  always means temperature; thickness never does.
- Selected ray: thickest and full black. Day rays: mid grey. Night rays: light
  grey.
- The face never rotates. The selection follows the finger.
- The ring is one control, not 24 buttons: a touch anywhere on it picks the
  nearest hour, and the ring band is at least 48 dp deep. Two 48 dp buttons,
  "Earlier" and "Later", step one hour for exact picks without dragging.
- The dial stops at both ends. Dragging past the last hour does not wrap to now;
  a small gap in the ring marks where the 24 hours begin and end.
- A light haptic marks each hour.
- Drags starting on the ring move the selection. Drags starting on the disc or
  outside the ring scroll the page.
- The selected hour drives the centre and the four hour tiles.
- "Now" returns to the current hour. So does reopening the app after 10 minutes.
- Current hour uses the live reading if it is under 1 hour old, otherwise the
  saved forecast for that hour. Other hours use the hourly forecast.
- Hours with no data have no ray and cannot be selected.
- Night hours turn the sun into a moon by cutting a crescent from the disc edge.
- Clouds follow the selected hour's cloud cover, from none to many. Rain adds
  falling strokes, snow adds dots.
- Screen readers get one adjustable control: "3 PM, 16 degrees, sunny, 10% rain".

### Days

- Shows every day the service returns. The current key returns 3, not 5.
- Bars share one scale so days can be compared.
- Tapping a day loads its full midnight to midnight into the dial, with noon
  selected. "Now" exits. Tapping Today does the same, and shows the current hour
  selected and past hours fainter.

### Detail tiles and sheets

| Tile | Shows | Sheet |
|---|---|---|
| Feels like | selected hour | actual, humidity, wind chill or heat index |
| Rain | chance for the selected hour | chance by hour, day total |
| Wind | speed and rotating arrow | gusts, direction, speed by hour |
| UV | value and ring out of 11 | by hour, advice by level |
| Humidity | selected hour | dew point |
| Air quality | current EPA level 1 to 6, in words | PM2.5, PM10, ozone, NO2 |
| Sun | sunrise and sunset | day length, moon phase |
| Visibility, pressure | selected hour | none, and drawn without the tap arrow |

Air quality exists only for now, so its tile says "Now" when another hour is
selected. Hourly charts in sheets are black bars with the selected hour solid.

## Cities

- Tapping the city name opens a sheet: search field, then saved cities.
- "Current location" is pinned first when location is allowed.
- Search starts at 2 characters, after a 300 ms pause, and shows city, region
  and country, because names repeat.
- Choosing a result saves it and switches to it. Up to 10 cities.
- Each row shows temperature and condition. Swipe or an Edit mode removes a
  city, with Undo. Edit mode also reorders.
- The last city used opens next time.

## First run

Same welcome artwork and wording, with animation cut to about 1.2 seconds, then
two buttons: "Use my location" and "Choose a city". Units start from the phone's
region, so the unit setup screen goes away and moves into Settings. Refusing
location leads to city search, never a dead end.

## Settings

A sheet using the current outlined toggles: temperature (C, F), wind and
distance (km, miles), rain and pressure (mm and mb, inches), theme (auto, light,
dark). Changes apply at once and persist.

## States

- Loading, first time: sun outline with rays growing in turn. No spinner.
- Refresh: pull down. Also automatic on open when data is over 30 minutes old.
- Offline with data: keep showing it, with "Updated 2 h ago" under the city.
- Saved forecast has no hours left from now on: treated as having no data.
- Offline without data, bad key, rate limit, city not found: a plain message and
  a "Try again" button. No error codes.

## Accessibility and layout

- Touch targets at least 48 dp. Text contrast at least 4.5:1, including greys.
- System text size respected to 200%: tiles grow or go two per row.
- Reduced motion: clouds stop, dial changes without animation.
- Under 600 dp wide: single column. 600 dp and over, including landscape: dial
  on the left, scrolling detail on the right. No orientation lock.

## Approaches

- A. One scroll: quickest, closest to today, but like most weather apps.
- **B. Sun dial, chosen by the owner:** most memorable, most work, needs careful
  gesture handling. City switching moves to the city name.
- C. Tabs: calmest, but the day is split across screens.

## How it is built (my calls)

- Flutter, existing packages where they still fit. The dial is drawn with
  CustomPainter; no chart package.
- Globals in vars.dart are replaced by small ChangeNotifier controllers for
  weather, cities and settings. No state management package.
- One weather client and one repository. Responses are cached per city as JSON
  in Hive; the old single-forecast cache is dropped and simply downloaded again.
- One theme file for colours, type, spacing and motion.
- Unused screens and packages are removed once nothing refers to them.
- The API key keeps coming from config.json and is never logged. The web build is
  only a build check. Hosting it publicly would expose the key and needs a small
  server first, which is out of scope.

## Done means

- Unit tests: hour window across midnight and time zones, units, ray scaling,
  touch angle to hour, caching, JSON parsing with missing fields.
- Widget tests: dial by tap, drag and screen reader action; cities; settings;
  offline and error states; 200% text; 360 dp and 900 dp widths.
- Analyzer has no issues in files we touch. Android and web builds pass.
- Checked on the S23 Ultra in light and dark mode, with the dial staying smooth.

## Settled after review (my calls)

One control instead of 24 tap targets, no wrap at the ends, fixed clock face,
eight thicker rays, how old data behaves, what tapping Today does, tiles without
a sheet, and web as a build check only.

## Left to the builder

Exact spacing, type sizes, curves, file layout, and advice wording.
