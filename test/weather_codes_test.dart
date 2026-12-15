import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weather_app/tabs.dart';
import 'package:weather_app/weather_api.dart';
import 'package:weather_app/weather_codes.dart';

// Run with: flutter test
void main() {
  test('weather codes are translated to text', () {
    expect(describeWeather(0), 'Clear sky');
    expect(describeWeather(63), 'Rain');
    expect(describeWeather(1234), 'Unknown');
  });

  test('weather codes get the right icon', () {
    expect(weatherIcon(0), Icons.wb_sunny);
    expect(weatherIcon(81), Icons.water_drop);
    expect(weatherIcon(86), Icons.ac_unit);
  });

  test('a clear night shows the moon, rain looks the same day and night', () {
    expect(weatherIcon(0, isDay: false), Icons.nightlight_round);
    expect(weatherIcon(1, isDay: false), Icons.nightlight_round);
    expect(weatherIcon(63, isDay: false), Icons.water_drop);
  });

  test('the background matches the weather and the time of day', () {
    expect(weatherBackground(0), 'assets/backgrounds/clear_day.jpg');
    expect(weatherBackground(0, isDay: false), 'assets/backgrounds/clear_night.jpg');
    expect(weatherBackground(3), 'assets/backgrounds/cloudy_day.jpg');
    expect(weatherBackground(75, isDay: false), 'assets/backgrounds/cloudy_night.jpg');
    expect(weatherBackground(95), 'assets/backgrounds/rain_day.jpg');
  });

  test('temperatures never show a negative zero', () {
    expect(formatTemp(-0.04), '0.0°C');
    expect(formatTemp(-0.0), '0.0°C');
    expect(formatTemp(-0.3), '-0.3°C');
  });

  test('every background exists in the app', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final code in [0, 3, 63]) {
      for (final isDay in [true, false]) {
        await rootBundle.load(weatherBackground(code, isDay: isDay));
      }
    }
  });

  test('day and night are read from the API answer', () {
    final forecast = Forecast.fromJson({
      'current': {'temperature_2m': 1, 'weather_code': 0, 'wind_speed_10m': 4, 'is_day': 0},
      'hourly': {
        'time': ['2026-12-15T04:00', '2026-12-15T12:00'],
        'temperature_2m': [1, 9],
        'weather_code': [0, 0],
        'wind_speed_10m': [4, 5],
        'is_day': [0, 1],
      },
      'daily': {
        'time': ['2026-12-15'],
        'temperature_2m_min': [-2],
        'temperature_2m_max': [11],
        'weather_code': [0],
      },
    });
    expect(forecast.current.isDay, false);
    expect([for (final h in forecast.today) h.isDay], [false, true]);
  });
}
