# weathur_app

A Flutter weather app using [WeatherAPI](https://www.weatherapi.com/).

## Setup

1. Copy `config.example.json` to `config.json` and add your WeatherAPI key.
   `config.json` is gitignored, so never commit it.
2. Run the app:

   ```bash
   flutter run --dart-define-from-file=config.json
   ```

Pass the same flag to `flutter build`.
