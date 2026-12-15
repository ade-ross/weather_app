import 'package:material_ui/material_ui.dart';
import 'temperature_chart.dart';
import 'weather_api.dart';
import 'weather_codes.dart';

// The 3 tabs are StatelessWidgets: they only show the data the page gives them.
// All the state (city, forecast, errors) lives in WeatherPage ("lifting state up").

const accentBlue = Color(0xFF64B5F6);
const accentOrange = Color(0xFFFFA726);

// Semi-transparent rounded box: keeps text readable over the background image
class GlassCard extends StatelessWidget {
  final Widget child;
  const GlassCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

// City in blue, region and country below
class PlaceHeader extends StatelessWidget {
  final City city;
  const PlaceHeader({super.key, required this.city});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          city.name,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: accentBlue),
        ),
        if (city.regionAndCountry.isNotEmpty)
          Text(city.regionAndCountry,
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
      ],
    );
  }
}

String formatTemp(double t) {
  final text = t.toStringAsFixed(1);
  return '${text == '-0.0' ? '0.0' : text}°C'; // -0.04 would be shown as "-0.0"
}

String twoDigits(int n) => n.toString().padLeft(2, '0');
const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

// ---------------- Currently ----------------
class CurrentlyTab extends StatelessWidget {
  final City city;
  final Forecast forecast;
  const CurrentlyTab({super.key, required this.city, required this.forecast});

  @override
  Widget build(BuildContext context) {
    final now = forecast.current;
    // Center + SingleChildScrollView: centered when there is room, scrollable when not
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PlaceHeader(city: city),
            const SizedBox(height: 32),
            Text(formatTemp(now.temperature),
                style: const TextStyle(
                    fontSize: 56, fontWeight: FontWeight.w300, color: accentOrange)),
            const SizedBox(height: 8),
            Text(describeWeather(now.code), style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 16),
            Icon(weatherIcon(now.code, isDay: now.isDay),
                size: 96, color: weatherColor(now.code, isDay: now.isDay)),
            const SizedBox(height: 24),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.air, color: accentBlue),
                const SizedBox(width: 8),
                Text('${now.wind.toStringAsFixed(1)} km/h',
                    style: const TextStyle(fontSize: 18)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- Today ----------------
class TodayTab extends StatelessWidget {
  final City city;
  final Forecast forecast;
  const TodayTab({super.key, required this.city, required this.forecast});

  @override
  Widget build(BuildContext context) {
    final hours = forecast.today;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          PlaceHeader(city: city),
          const SizedBox(height: 16),
          GlassCard(
            child: TemperatureChart(
              title: "Today's temperatures",
              series: [
                ChartSeries(
                  values: [for (final h in hours) h.temperature],
                  color: accentOrange,
                  label: 'Temperature',
                ),
              ],
              xLabels: [for (final h in hours) '${twoDigits(h.time.hour)}:00'],
              labelEvery: 3, // one label every 3 hours
            ),
          ),
          const SizedBox(height: 16),
          // horizontal scrollable list, one card per hour
          SizedBox(
            height: 150,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: hours.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) => _HourCard(hour: hours[index]),
            ),
          ),
        ],
      ),
    );
  }
}

class _HourCard extends StatelessWidget {
  final HourWeather hour;
  const _HourCard({required this.hour});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 84,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('${twoDigits(hour.time.hour)}:00',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          Icon(weatherIcon(hour.code, isDay: hour.isDay),
              color: weatherColor(hour.code, isDay: hour.isDay), size: 28),
          Text(formatTemp(hour.temperature), style: const TextStyle(color: accentOrange)),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.air, size: 14, color: accentBlue),
              const SizedBox(width: 2),
              Text('${hour.wind.toStringAsFixed(0)} km/h', style: const TextStyle(fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------- Weekly ----------------
class WeeklyTab extends StatelessWidget {
  final City city;
  final Forecast forecast;
  const WeeklyTab({super.key, required this.city, required this.forecast});

  @override
  Widget build(BuildContext context) {
    final days = forecast.week;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          PlaceHeader(city: city),
          const SizedBox(height: 16),
          GlassCard(
            child: TemperatureChart(
              title: 'Weekly temperatures',
              series: [
                ChartSeries(
                  values: [for (final d in days) d.min],
                  color: accentBlue,
                  label: 'Min temperature',
                ),
                ChartSeries(
                  values: [for (final d in days) d.max],
                  color: accentOrange,
                  label: 'Max temperature',
                ),
              ],
              xLabels: [for (final d in days) weekdays[d.date.weekday - 1]],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 170,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: days.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) => _DayCard(day: days[index]),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  final DayWeather day;
  const _DayCard({required this.day});

  @override
  Widget build(BuildContext context) {
    final d = day.date;
    return Container(
      width: 96,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(weekdays[d.weekday - 1], style: const TextStyle(fontWeight: FontWeight.w600)),
          Text('${twoDigits(d.day)}/${twoDigits(d.month)}',
              style: const TextStyle(fontSize: 12, color: Colors.white70)),
          Icon(weatherIcon(day.code), color: weatherColor(day.code), size: 28),
          Text('${formatTemp(day.max)} max', style: const TextStyle(color: accentOrange, fontSize: 12)),
          Text('${formatTemp(day.min)} min', style: const TextStyle(color: accentBlue, fontSize: 12)),
        ],
      ),
    );
  }
}
