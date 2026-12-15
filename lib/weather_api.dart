import 'dart:convert';
import 'package:http/http.dart' as http;

// ---------- Data classes: the app works with these, not with raw JSON ----------

class City {
  final String name;
  final String region;
  final String country;
  final double latitude;
  final double longitude;

  const City({
    required this.name,
    required this.region,
    required this.country,
    required this.latitude,
    required this.longitude,
  });

  // From one result of the Open-Meteo geocoding API
  factory City.fromJson(Map<String, dynamic> json) => City(
        name: json['name'] as String? ?? '',
        region: json['admin1'] as String? ?? '',
        country: json['country'] as String? ?? '',
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
      );

  // "Île-de-France, France" (skips empty parts)
  String get regionAndCountry =>
      [region, country].where((part) => part.isNotEmpty).join(', ');
}

class CurrentWeather {
  final double temperature; // °C
  final int code;           // WMO weather code
  final double wind;        // km/h
  final bool isDay;         // false between sunset and sunrise, in the city
  const CurrentWeather(this.temperature, this.code, this.wind, this.isDay);
}

class HourWeather {
  final DateTime time;
  final double temperature;
  final int code;
  final double wind;
  final bool isDay;
  const HourWeather(this.time, this.temperature, this.code, this.wind, this.isDay);
}

class DayWeather {
  final DateTime date;
  final double min;
  final double max;
  final int code;
  const DayWeather(this.date, this.min, this.max, this.code);
}

class Forecast {
  final CurrentWeather current;
  final List<HourWeather> today; // the 24 hours of today
  final List<DayWeather> week;   // the next 7 days

  const Forecast(this.current, this.today, this.week);

  // Any missing or wrong field throws here, so the UI never gets broken data.
  factory Forecast.fromJson(Map<String, dynamic> json) {
    final c = json['current'] as Map<String, dynamic>;
    final h = json['hourly'] as Map<String, dynamic>;
    final d = json['daily'] as Map<String, dynamic>;
    final hours = h['time'] as List;
    final days = d['time'] as List;

    return Forecast(
      CurrentWeather(_num(c['temperature_2m']), _num(c['weather_code']).toInt(),
          _num(c['wind_speed_10m']), _num(c['is_day']) == 1),
      [
        // hourly data starts at 00:00 today: the first 24 values are today
        for (var i = 0; i < hours.length && i < 24; i++)
          HourWeather(
            DateTime.parse(hours[i] as String),
            _num(h['temperature_2m'][i]),
            _num(h['weather_code'][i]).toInt(),
            _num(h['wind_speed_10m'][i]),
            _num(h['is_day'][i]) == 1,
          ),
      ],
      [
        for (var i = 0; i < days.length; i++)
          DayWeather(
            DateTime.parse(days[i] as String),
            _num(d['temperature_2m_min'][i]),
            _num(d['temperature_2m_max'][i]),
            _num(d['weather_code'][i]).toInt(),
          ),
      ],
    );
  }
}

double _num(dynamic value) => (value as num).toDouble();

// ---------- The three web APIs ----------

class WeatherApi {
  final _client = http.Client(); // one reused connection: faster on mobile data
  static const _timeout = Duration(seconds: 10);

  void close() => _client.close();

  // GET with one automatic retry (weak signal) before giving up
  Future<http.Response> _get(Uri url) async {
    try {
      return await _client.get(url).timeout(_timeout);
    } catch (_) {
      await Future.delayed(const Duration(seconds: 1));
      return await _client.get(url).timeout(_timeout);
    }
  }

  // City name -> up to 5 matching cities (Open-Meteo geocoding)
  Future<List<City>> searchCities(String query) async {
    final url = Uri.https('geocoding-api.open-meteo.com', '/v1/search',
        {'name': query, 'count': '5', 'language': 'en'});
    final response = await _get(url);
    if (response.statusCode == 400) return []; // invalid name = no result
    if (response.statusCode != 200) {
      throw Exception('Geocoding error ${response.statusCode}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final results = data['results'] as List? ?? []; // missing = no results
    return [for (final r in results) City.fromJson(r as Map<String, dynamic>)];
  }

  // GPS coordinates -> city (BigDataCloud, free, no key, for the device's own position).
  // If it fails, the coordinates themselves are used as the name.
  Future<City> cityFromCoordinates(double lat, double lon) async {
    final fallback = City(
      name: '${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}',
      region: '',
      country: '',
      latitude: lat,
      longitude: lon,
    );
    try {
      final url = Uri.https('api.bigdatacloud.net', '/data/reverse-geocode-client', {
        'latitude': '$lat',
        'longitude': '$lon',
        'localityLanguage': 'en',
      });
      final response = await _get(url);
      if (response.statusCode != 200) return fallback;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final String city = data['city'] ?? '';
      final String locality = data['locality'] ?? '';
      final name = city.isNotEmpty ? city : locality;
      if (name.isEmpty) return fallback;
      return City(
        name: name,
        region: data['principalSubdivision'] ?? '',
        country: data['countryName'] ?? '',
        latitude: lat,
        longitude: lon,
      );
    } catch (_) {
      return fallback;
    }
  }

  // City -> current, hourly (today) and daily (7 days) weather (Open-Meteo forecast)
  Future<Forecast> fetchForecast(City city) async {
    final url = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': '${city.latitude}',
      'longitude': '${city.longitude}',
      'current': 'temperature_2m,weather_code,wind_speed_10m,is_day',
      'hourly': 'temperature_2m,weather_code,wind_speed_10m,is_day',
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min',
      'timezone': 'auto', // times in the city's local time
      'forecast_days': '7',
    });
    final response = await _get(url);
    if (response.statusCode != 200) {
      throw Exception('Forecast error ${response.statusCode}');
    }
    return Forecast.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }
}
