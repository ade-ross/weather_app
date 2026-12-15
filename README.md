# Advanced Weather App

A weather app built with **Flutter**, from the last module of the *Piscine Mobile* at **42 Madrid**.

It shows the weather where you are (GPS) or for any city you search, in three tabs, with temperature charts.

## Features

- **Search bar** with suggestions (up to 5 cities, with region and country) that update as you type
- **Geolocation button**: weather for your current position, with permission handling
- **Currently**: temperature, description, icon and wind speed
- **Today**: chart of the temperature over the day + scrollable hourly list (time, icon, temperature, wind)
- **Weekly**: chart of min and max temperatures + scrollable daily list (day, icon, min, max)
- **Error handling**: no connection, GPS off, permission denied, city not found, all with a *Retry* button
- **Day and night**: moon instead of sun after sunset, and a background that matches the weather (clear, cloudy, rain)
- Dark theme, adapts to landscape and small screens

## Screenshots

<p align="center">
  <img src="screenshots/currently.png" width="250">
  <img src="screenshots/today.png" width="250">
  <img src="screenshots/weekly.png" width="250">
</p>

The background follows the weather and the time of day in the city you search:

<p align="center">
  <img src="screenshots/clear_day.png" width="250">
  <img src="screenshots/rain_day.png" width="250">
</p>

## Run it

Requires Flutter 3.50 or newer.

```bash
flutter pub get
flutter run            # pick your phone, Chrome or desktop
```

Install it on an Android phone:

```bash
flutter build apk --release
# then install build/app/outputs/flutter-apk/app-release.apk
```

> GPS works on Android, iOS and web. On Linux desktop, use the search bar.

## Project structure

```
lib/
├── main.dart               # app, page state (GPS, search, loading, errors), layout
├── weather_api.dart        # HTTP calls + data classes (City, Forecast, ...)
├── weather_codes.dart      # WMO weather code -> description, icon, color, background
├── tabs.dart               # Currently / Today / Weekly tabs and shared widgets
└── temperature_chart.dart  # line chart drawn with CustomPainter (no chart package)
assets/
└── backgrounds/            # clear / cloudy / rain, day and night
```

## APIs

- [Open-Meteo](https://open-meteo.com/): forecast and city search (free, no API key)
- [BigDataCloud](https://www.bigdatacloud.com/): reverse geocoding of the GPS position (free client-side API, no key)

## Packages

- [`http`](https://pub.dev/packages/http)
- [`geolocator`](https://pub.dev/packages/geolocator)
