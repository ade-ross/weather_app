import 'dart:ui' show PointerDeviceKind;
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'tabs.dart';
import 'weather_api.dart';
import 'weather_codes.dart';

const connectionError =
    'The service connection is lost, please check your internet connection or try again later';

void main() => runApp(const WeatherApp());

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Weather',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark, colorSchemeSeed: Colors.orange),
      // lets you drag the horizontal lists with the mouse too (Chrome / Linux)
      scrollBehavior: const MaterialScrollBehavior().copyWith(dragDevices: {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
      }),
      home: const WeatherPage(),
    );
  }
}

class WeatherPage extends StatefulWidget {
  const WeatherPage({super.key});

  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> {
  final api = WeatherApi();
  final searchController = TextEditingController();

  City? city;             // the place shown in the tabs
  Forecast? forecast;     // its weather
  // kept while a new city loads, so the background changes only once
  String background = weatherBackground(3, isDay: false);
  List<City> suggestions = [];
  String? error;
  VoidCallback? retryAction;
  bool loading = true;
  int requestId = 0;      // only the latest location/weather request may update the screen

  bool isCurrent(int id) => mounted && id == requestId;

  @override
  void initState() {
    super.initState();
    getLocation(); // at startup: weather of where you are
  }

  @override
  void dispose() {
    searchController.dispose();
    api.close();
    super.dispose();
  }

  // ---------------- GPS ----------------

  Future<void> getLocation() async {
    final id = ++requestId;
    FocusManager.instance.primaryFocus?.unfocus();
    searchController.clear();
    setState(() {
      loading = true;
      error = null;
      retryAction = null;
      suggestions = [];
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (isCurrent(id)) {
          showError('Location services are disabled, please turn on GPS or search for a city',
              retry: getLocation);
        }
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!isCurrent(id)) return;
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        showError('Geolocation is not available, please enable it in your App settings',
            retry: getLocation);
        return;
      }
      final position = await currentOrLastPosition();
      if (!isCurrent(id)) return;
      if (position == null) {
        showError('Could not get your location, please check your GPS and internet connection',
            retry: getLocation);
        return;
      }
      final place = await api.cityFromCoordinates(position.latitude, position.longitude);
      if (!isCurrent(id)) return;
      await loadWeather(place, id);
    } catch (_) {
      // e.g. Linux desktop: the geolocator plugin has no implementation there
      if (isCurrent(id)) {
        showError('Geolocation is not available on this device, please search for a city',
            retry: getLocation);
      }
    }
  }

  // A fresh GPS fix; if it takes too long, a recent (< 5 min) last known position
  Future<Position?> currentOrLastPosition() async {
    try {
      return await Geolocator.getCurrentPosition().timeout(const Duration(seconds: 10));
    } catch (_) {
      try {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null &&
            DateTime.now().difference(last.timestamp) < const Duration(minutes: 5)) {
          return last;
        }
      } catch (_) {
        // not supported on this platform (web)
      }
      return null;
    }
  }

  // ---------------- Search ----------------

  // Called at every letter typed
  Future<void> onSearchChanged(String text) async {
    final query = text.trim();
    if (query.length < 2) {
      setState(() => suggestions = []);
      return;
    }
    try {
      final results = await api.searchCities(query);
      // the user kept typing: this answer is outdated, ignore it
      if (!mounted || query != searchController.text.trim()) return;
      setState(() => suggestions = results);
    } catch (_) {
      if (mounted && query == searchController.text.trim()) {
        showError(connectionError, retry: () {
          setState(() => error = null);
          onSearchChanged(query);
        });
      }
    }
  }

  // Enter on the keyboard: take the first result
  Future<void> onSearchSubmitted(String text) async {
    final query = text.trim();
    if (query.isEmpty) return;
    try {
      final results = await api.searchCities(query);
      if (!mounted) return;
      if (results.isEmpty) {
        showError('Could not find any result for "$query"');
      } else {
        selectCity(results.first);
      }
    } catch (_) {
      if (mounted) showError(connectionError, retry: () => onSearchSubmitted(query));
    }
  }

  void clearSearch() {
    searchController.clear(); // clear() does not call onChanged, so update by hand
    setState(() => suggestions = []);
  }

  void selectCity(City selected) {
    FocusManager.instance.primaryFocus?.unfocus(); // close the keyboard
    searchController.clear();
    setState(() => suggestions = []);
    loadWeather(selected, ++requestId);
  }

  // ---------------- Weather ----------------

  Future<void> loadWeather(City place, int id) async {
    setState(() {
      city = place;
      forecast = null;
      loading = true;
      error = null;
      retryAction = null;
    });
    try {
      final result = await api.fetchForecast(place);
      if (!isCurrent(id)) return;
      setState(() {
        forecast = result;
        background = weatherBackground(result.current.code, isDay: result.current.isDay);
        loading = false;
      });
    } catch (_) {
      if (isCurrent(id)) {
        showError(connectionError, retry: () => loadWeather(place, ++requestId));
      }
    }
  }

  void showError(String message, {VoidCallback? retry}) {
    setState(() {
      suggestions = [];
      loading = false;
      error = message;
      retryAction = retry;
    });
  }

  // ---------------- UI ----------------

  // Centered when there is room, scrollable when there isn't (landscape, keyboard)
  Widget centered(Widget child) => Center(
        child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: child),
      );

  // What every tab shows: error, spinner, placeholder or the real content
  Widget buildTab(Widget Function(City city, Forecast forecast) content) {
    if (error != null) {
      return centered(
        GlassCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
              const SizedBox(height: 12),
              Text(error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 18)),
              if (retryAction != null) ...[
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: retryAction,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      );
    }
    if (loading) return const Center(child: CircularProgressIndicator());
    final c = city;
    final f = forecast;
    if (c == null || f == null) {
      return centered(const Text('Search for a city or use your location',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 18)));
    }
    return content(c, f);
  }

  Widget buildSuggestions() {
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: suggestions.length,
      separatorBuilder: (context, index) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final c = suggestions[index];
        return Material(
          color: Colors.black.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: const Icon(Icons.location_city, color: accentBlue),
            title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: c.regionAndCountry.isEmpty
                ? null
                : Text(c.regionAndCountry, style: const TextStyle(color: Colors.white70)),
            onTap: () => selectCity(c),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final short = size.height < 200;
    final narrow = size.width < 300 || short;
    final barColor = Colors.black.withValues(alpha: 0.35);

    // The background image is painted ONCE, under everything.
    // The Scaffold is transparent, so the tabs slide over a fixed background.
    // AnimatedContainer fades from one image to the next when the weather changes.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 600),
      decoration: BoxDecoration(
        color: const Color(0xFF0E0E1A), // visible only until the image is loaded
        image: DecorationImage(
          image: AssetImage(background),
          fit: BoxFit.cover,
        ),
      ),
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: barColor,
            surfaceTintColor: Colors.transparent,
            scrolledUnderElevation: 0,
            toolbarHeight: short ? 48 : 64,
            titleSpacing: 12,
            title: TextField(
              controller: searchController,
              onChanged: onSearchChanged,
              onSubmitted: onSearchSubmitted,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search location...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchController.text.isEmpty
                    ? null
                    : IconButton(icon: const Icon(Icons.close), onPressed: clearSearch),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.12),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: IconButton.filled(
                  onPressed: getLocation,
                  tooltip: 'Use my location',
                  icon: const Icon(Icons.near_me),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: suggestions.isNotEmpty
                ? buildSuggestions()
                : TabBarView(
                    children: [
                      buildTab((c, f) => CurrentlyTab(city: c, forecast: f)),
                      buildTab((c, f) => TodayTab(city: c, forecast: f)),
                      buildTab((c, f) => WeeklyTab(city: c, forecast: f)),
                    ],
                  ),
          ),
          bottomNavigationBar: BottomAppBar(
            color: barColor,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            padding: EdgeInsets.zero,
            height: short ? 56 : null,
            child: TabBar(
              labelColor: accentOrange,
              unselectedLabelColor: Colors.white70,
              indicatorColor: accentOrange,
              dividerColor: Colors.transparent,
              tabs: [
                Tab(icon: const Icon(Icons.access_time), text: narrow ? null : 'Currently'),
                Tab(icon: const Icon(Icons.today), text: narrow ? null : 'Today'),
                Tab(icon: const Icon(Icons.calendar_month), text: narrow ? null : 'Weekly'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
