import 'package:flutter/foundation.dart';

import '../config.dart';
import '../models/weather.dart';
import '../services/local_db.dart';
import '../services/location_service.dart';
import '../services/weather_service.dart';

/// Аппын бүх төлөв (Provider + ChangeNotifier).
/// Өгөгдөл: Hive (NoSQL, утсан дотор). Цаг агаар: Open-Meteo-оос шууд.
class AppState extends ChangeNotifier {
  final LocalDb db = LocalDb();
  final WeatherService _weather = WeatherService();
  final LocationService _location = LocationService();

  static const cacheTtl = Duration(minutes: 10);

  bool initialized = false;
  bool loading = false;
  String? error;
  String units = 'metric'; // metric = °C, м/с ; imperial = °F, mph

  City? city;
  WeatherData? weather;
  List<City> favorites = [];
  List<City> history = [];

  Future<void> init() async {
    await db.init();
    units = db.units;
    favorites = db.getFavorites();
    history = db.getHistory();
    initialized = true;
    notifyListeners();

    final last = db.lastCity;
    if (last != null && !last.isCurrentLocation) {
      await selectCity(last);
    } else {
      // Анх нээхэд (эсвэл өмнө нь байршлаар харж байсан бол) GPS, болохгүй бол Улаанбаатар
      final ok = await useMyLocation(silent: true);
      if (!ok) await selectCity(last ?? _defaultCity);
    }
  }

  City get _defaultCity => const City(
        name: AppConfig.defaultCityName,
        country: AppConfig.defaultCountry,
        lat: AppConfig.defaultLat,
        lon: AppConfig.defaultLon,
      );

  String _cacheKey(City c, String u) => 'wx:${c.lat.toStringAsFixed(2)}:${c.lon.toStringAsFixed(2)}:$u';

  /// Кэшээс эсвэл Open-Meteo-оос цаг агаар авна (Хотууд дэлгэц ч ашиглана)
  Future<WeatherData> weatherFor(City c) async {
    final key = _cacheKey(c, units);
    final cached = db.getCache(key);
    if (cached != null) return WeatherData.fromJson(cached);
    try {
      final data = await _weather.fetchForecast(c.lat, c.lon, units: units);
      await db.putCache(key, data, cacheTtl);
      return WeatherData.fromJson(data);
    } on WeatherException {
      // Интернэтгүй үед хугацаа нь дууссан хадгалсан мэдээг харуулна
      final stale = db.getCache(key, allowStale: true);
      if (stale != null) return WeatherData.fromJson(stale);
      rethrow;
    }
  }

  Future<void> selectCity(City c) async {
    city = c;
    weather = null;
    await db.setLastCity(c);
    await refresh();
    if (!c.isCurrentLocation && error == null) {
      await db.addHistory(c);
      history = db.getHistory();
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    final c = city;
    if (c == null) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final w = await weatherFor(c);
      if (city == c) weather = w; // хооронд нь хот солиогүй бол
    } on WeatherException catch (e) {
      error = e.message;
    } catch (e) {
      error = 'Алдаа гарлаа: $e';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// GPS байршлаар цаг агаар харах. Амжилттай бол true.
  Future<bool> useMyLocation({bool silent = false}) async {
    try {
      loading = true;
      notifyListeners();
      final pos = await _location.currentPosition();
      await selectCity(City(
        name: 'Миний байршил',
        lat: pos.latitude,
        lon: pos.longitude,
        isCurrentLocation: true,
      ));
      return true;
    } on LocationException catch (e) {
      if (!silent) error = e.message;
    } catch (_) {
      if (!silent) error = 'Байршлыг тодорхойлж чадсангүй';
    }
    loading = false;
    notifyListeners();
    return false;
  }

  /// Хот хайх (үр дүнг 1 өдөр кэшлэнэ)
  Future<List<City>> searchCities(String q) async {
    final key = 'geo:mn:${q.toLowerCase()}';
    final cached = db.getCache(key);
    if (cached != null) {
      return (cached['results'] as List).map((e) => City.fromJson(e as Map<String, dynamic>)).toList();
    }
    final results = await _weather.searchCities(q);
    await db.putCache(key, {'results': results.map((c) => c.toJson()).toList()}, const Duration(days: 1));
    return results;
  }

  Future<void> setUnits(String u) async {
    if (u == units) return;
    units = u;
    await db.setUnits(u);
    await refresh();
  }

  // ---------- Хадгалсан хотууд ----------
  Future<void> loadFavorites() async {
    favorites = db.getFavorites();
    notifyListeners();
  }

  City? favoriteFor(City c) {
    for (final f in favorites) {
      if (f.sameAs(c)) return f;
    }
    return null;
  }

  bool isFavorite(City c) => favoriteFor(c) != null;

  /// Нэмсэн бол true, хассан бол false
  Future<bool> toggleFavorite(City c) async {
    final existing = favoriteFor(c);
    if (existing != null) {
      await removeFavorite(existing);
      return false;
    }
    try {
      await db.addFavorite(c);
    } on StateError catch (e) {
      throw WeatherException(e.message); // toString() нь зөвхөн мессежийг харуулна
    }
    favorites = db.getFavorites();
    notifyListeners();
    return true;
  }

  Future<void> removeFavorite(City c) async {
    if (c.id == null) return;
    favorites = favorites.where((f) => f.id != c.id).toList();
    notifyListeners();
    await db.removeFavorite(c.id!);
  }

  // ---------- Түүх ----------
  Future<void> loadHistory() async {
    history = db.getHistory();
    notifyListeners();
  }

  Future<void> clearHistory() async {
    await db.clearHistory();
    history = [];
    notifyListeners();
  }
}
