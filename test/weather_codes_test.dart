import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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
}
