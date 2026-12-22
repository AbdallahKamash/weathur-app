# Immersive sky and home screen widgets

Status: approved 2026-12-22. Adds to `2026-12-22-sun-dial-redesign-design.md`,
and replaces its "no home screen widgets" non-goal.

## Why

The owner asked to make the app "more immersive" and to add iOS and Android
widgets "with the same designs and looks and feeling".

## Goals

- The weather fills the screen instead of sitting in a box behind the dial.
- What moves is driven by real readings, never by decoration.
- A widget is recognisably the same sun dial, and as current as the phone allows.

## Unchanged

Black and off-white, Clash Display, no gradients, glass or accent colour.
Missing data is a dash. Everything stops with reduced motion.

## App

- **Sky:** full screen, behind the status bar. Clouds have depth: far ones are
  smaller, lighter and slower. Clouds stay whole at the top and bottom.
- **Readings to motion:** wind speed and direction move the clouds and slant the
  rain; rainfall sets how many drops; clear nights have stars; fog is drifting
  bands; thunder is a bolt, at most one every few seconds. Speeds ease between
  hours, so nothing jumps.
- **Night:** with the theme on Auto, the app is light for a day hour and dark for
  a night hour. The change spreads as a circle from the finger. A plain
  crossfade was ruled out: halfway through, both colours are
  the same grey and the page goes blank. Light and Dark in settings still win.
- **Small dial:** once the dial scrolls away, a bar holds a small working copy
  with the hour, temperature and condition. Tapping it goes back to the top.
- **Opening:** the rays grow out of the disc one after another, once.

## Widgets

| Size | Shows |
|---|---|
| Small | dial, temperature |
| Medium | dial, city, condition, one useful line, next hours |
| Large | the same, plus feels like, wind and the days |
| iPhone Lock Screen | round, rectangular and one line |

- The useful line is the next rain or snow, else what it feels like. When the
  forecast is over 3 hours old it says when it was updated.
- Auto theme follows day and night, like the app.
- Text is cut out of the disc, so tinted and clear iOS home screens keep it.
- No city, or no hours left: the outlined sun and "Open Weathur".

## Approaches

- **Native drawing, chosen:** WidgetKit with SwiftUI, and an Android widget drawn
  on a Canvas into RemoteViews. Same measurements as the app's dial.
- Pictures sent by the app: quicker, but stale, and wrong in tinted mode.
- `home_widget` and Glance: more dependencies for what one small channel does.

## Data

- The app hands over one JSON text when the forecast, city, units or theme
  changes, not on every dragged hour. It holds the raw weather reply, so each
  platform has one parser for the app's copy and its own downloads.
- Widgets pick the current hour themselves, by the app's rule: the live reading
  if under 1 hour old, else that hour's forecast.
- Widgets download again when the forecast is over an hour old and the phone
  allows it. An older copy from the app never replaces a newer one.
- The API key is stored in the app's private storage and is never logged.
- "Current location" uses the last place the app saw.

## Plan

Carried out in this session, task by task, each with its own check.

1. `WidgetSync` in Dart, over the channel `weathur/widgets`. Test: one send per
   real change, none for a dragged hour; empty when the last city goes.
2. `test/fixtures/widget_cases.json`, written by a Dart test from the app's own
   logic. Kotlin and Swift must reproduce it.
3. Android: model, renderer, provider, refresh job. Test: the shared cases.
4. iOS: model, dial, views, timeline, extension target. Test: the shared cases.
5. App: sky, night, small dial, opening. Tests for each, plus the old suite.
6. Both phones: every size, light and dark, tinted, offline.

## Review focus

- the hour or the day rolls over while the app is closed
- a city in another, or a half-hour, time zone
- readings missing from the reply
- a forecast that has run out
- the last city is removed
