# weathur_app

A black and white Flutter weather app using [WeatherAPI](https://www.weatherapi.com/).
The sun is the control: each of its 24 rays is an hour, and a longer ray is a
warmer one. Drag around the ring to see the weather at that time.

<p>
  <img src="docs/screenshots/dial.png" width="30%" alt="Sun dial showing tomorrow at noon in London">
  <img src="docs/screenshots/dark.png" width="30%" alt="Sun dial in dark mode">
  <img src="docs/screenshots/search.png" width="30%" alt="Searching for a city">
</p>

- The sky moves with the real wind, rain, snow and cloud, and night falls when you
  turn to a night hour
- Home screen widgets on iPhone and Android, and Lock Screen widgets on iPhone
- Hourly temperature, rain, wind and UV, with details behind each tile
- Up to 10 saved cities, with or without location access
- Works offline with the last forecast
- Celsius or Fahrenheit, km or miles, mm or inches, light or dark

## Setup

1. Copy `config.example.json` to `config.json` and add your WeatherAPI key.
   `config.json` is gitignored, so never commit it.
2. Run the app:

   ```bash
   flutter run --dart-define-from-file=config.json
   ```

Pass the same flag to `flutter build`.

The iPhone app's ID and team are in `ios/Flutter/Weathur.xcconfig`.
`ios/Tools/check_widgets.sh` checks the iPhone widgets against the app on a Mac.
