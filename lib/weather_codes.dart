import 'package:material_ui/material_ui.dart';

// Open-Meteo returns a WMO weather code (a number) instead of a text.
// These functions turn it into a description, an icon and a color.

String describeWeather(int code) => switch (code) {
      0 => 'Clear sky',
      1 => 'Mainly clear',
      2 => 'Partly cloudy',
      3 => 'Overcast',
      45 || 48 => 'Fog',
      51 || 53 || 55 => 'Drizzle',
      56 || 57 => 'Freezing drizzle',
      61 => 'Light rain',
      63 => 'Rain',
      65 => 'Heavy rain',
      66 || 67 => 'Freezing rain',
      71 => 'Light snow',
      73 => 'Snow',
      75 => 'Heavy snow',
      77 => 'Snow grains',
      80 || 81 || 82 => 'Rain showers',
      85 || 86 => 'Snow showers',
      95 => 'Thunderstorm',
      96 || 99 => 'Thunderstorm with hail',
      97 => 'Severe thunderstorm',
      _ => 'Unknown',
    };

// At night a clear sky shows the moon instead of the sun
IconData weatherIcon(int code, {bool isDay = true}) => switch (code) {
      0 || 1 when !isDay => Icons.nightlight_round,
      0 || 1 => Icons.wb_sunny,
      2 => Icons.wb_cloudy,
      3 => Icons.cloud,
      45 || 48 => Icons.blur_on,
      >= 51 && <= 57 => Icons.grain,
      >= 61 && <= 67 || >= 80 && <= 82 => Icons.water_drop,
      >= 71 && <= 77 || 85 || 86 => Icons.ac_unit,
      >= 95 && <= 99 => Icons.thunderstorm,
      _ => Icons.help_outline,
    };

Color weatherColor(int code, {bool isDay = true}) => switch (code) {
      0 || 1 when !isDay => Colors.indigo.shade100,
      0 || 1 => Colors.amber,
      2 || 3 || 45 || 48 => Colors.blueGrey.shade200,
      >= 71 && <= 77 || 85 || 86 => Colors.white,
      >= 95 && <= 99 => Colors.deepPurple.shade200,
      _ => Colors.lightBlue.shade200, // drizzle and rain
    };

// Background image that matches the sky: clear, cloudy or rain + day or night
String weatherBackground(int code, {bool isDay = true}) {
  final sky = switch (code) {
    0 || 1 => 'clear',
    >= 51 && <= 67 || >= 80 && <= 82 || >= 95 && <= 99 => 'rain',
    _ => 'cloudy', // clouds, fog and snow
  };
  return 'assets/backgrounds/${sky}_${isDay ? 'day' : 'night'}.jpg';
}
