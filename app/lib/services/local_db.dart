import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import '../models/weather.dart';

/// NoSQL өгөгдлийн сан: Hive (утсан дотор хадгалдаг түлхүүр-утга / баримт сан).
/// Box бүр нь NoSQL "collection"-той адил. Утга бүрийг JSON баримт хэлбэрээр хадгална.
///
///   favorites  – хадгалсан хотууд   { id → {name, country, admin1, lat, lon, createdAt} }
///   history    – хайлтын түүх       { "нэр|улс" → {name, country, lat, lon, searchedAt} }
///   cache      – цаг агаарын кэш    { "wx:47.91:106.88:metric" → {data, expiresAt} }
///   settings   – тохиргоо           { units, lastCity }
class LocalDb {
  static const maxFavorites = 20;
  static const maxHistory = 15;

  late Box<String> _favorites;
  late Box<String> _history;
  late Box<String> _cache;
  late Box<String> _settings;

  Future<void> init() async {
    await Hive.initFlutter('tsag_agaar');
    _favorites = await Hive.openBox<String>('favorites');
    _history = await Hive.openBox<String>('history');
    _cache = await Hive.openBox<String>('cache');
    _settings = await Hive.openBox<String>('settings');
    await _purgeOldCache();
  }

  Map<String, dynamic> _decode(String s) => jsonDecode(s) as Map<String, dynamic>;

  // ---------------- Хадгалсан хотууд ----------------
  List<City> getFavorites() {
    final docs = _favorites.keys.map((k) => MapEntry(k.toString(), _decode(_favorites.get(k)!))).toList()
      ..sort((a, b) => (a.value['createdAt'] as String).compareTo(b.value['createdAt'] as String));
    return docs.map((e) => City.fromJson({...e.value, 'id': e.key})).toList();
  }

  /// Нэмэгдсэн хотыг (id-тай) буцаана. Аль хэдийн байвал байгааг нь буцаана.
  Future<City> addFavorite(City c) async {
    for (final f in getFavorites()) {
      if (f.sameAs(c)) return f;
    }
    if (_favorites.length >= maxFavorites) {
      throw StateError('Хамгийн ихдээ $maxFavorites хот хадгална');
    }
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final doc = Map<String, dynamic>.from(c.toJson())
      ..remove('id')
      ..['isCurrentLocation'] = false
      ..['createdAt'] = DateTime.now().toIso8601String();
    await _favorites.put(id, jsonEncode(doc));
    return c.copyWith(id: id);
  }

  Future<void> removeFavorite(String id) => _favorites.delete(id);

  // ---------------- Хайлтын түүх ----------------
  List<City> getHistory() {
    final docs = _history.values.map(_decode).toList()
      ..sort((a, b) => (b['searchedAt'] as String).compareTo(a['searchedAt'] as String));
    return docs
        .take(maxHistory)
        .map((m) => City(
              name: m['name'] as String,
              country: (m['country'] ?? '') as String,
              lat: (m['lat'] as num).toDouble(),
              lon: (m['lon'] as num).toDouble(),
            ))
        .toList();
  }

  /// Нэг хот давхардахгүй: ижил түлхүүрээр дарж бичнэ (upsert)
  Future<void> addHistory(City c) async {
    await _history.put('${c.name}|${c.country}', jsonEncode({
      'name': c.name,
      'country': c.country,
      'lat': c.lat,
      'lon': c.lon,
      'searchedAt': DateTime.now().toIso8601String(),
    }));
    // хамгийн хуучныг устгаж 15-аас хэтрүүлэхгүй
    if (_history.length > maxHistory) {
      final entries = _history.keys.map((k) => MapEntry(k, _decode(_history.get(k)!)['searchedAt'] as String)).toList()
        ..sort((a, b) => a.value.compareTo(b.value));
      for (final e in entries.take(_history.length - maxHistory)) {
        await _history.delete(e.key);
      }
    }
  }

  Future<int> clearHistory() => _history.clear();

  // ---------------- Кэш ----------------
  /// Хугацаа нь дуусаагүй кэш. [allowStale] үед хугацаа дууссан ч буцаана (интернэтгүй үед).
  Map<String, dynamic>? getCache(String key, {bool allowStale = false}) {
    final s = _cache.get(key);
    if (s == null) return null;
    final doc = _decode(s);
    final expired = DateTime.parse(doc['expiresAt'] as String).isBefore(DateTime.now());
    if (expired && !allowStale) return null;
    return doc['data'] as Map<String, dynamic>;
  }

  Future<void> putCache(String key, Map<String, dynamic> data, Duration ttl) => _cache.put(
        key,
        jsonEncode({'data': data, 'expiresAt': DateTime.now().add(ttl).toIso8601String()}),
      );

  /// 2 хоногоос дээш хугацаа өнгөрсөн кэшийг устгана
  Future<void> _purgeOldCache() async {
    final limit = DateTime.now().subtract(const Duration(days: 2));
    final old = _cache.keys.where((k) {
      final exp = DateTime.tryParse(_decode(_cache.get(k)!)['expiresAt'] as String? ?? '');
      return exp == null || exp.isBefore(limit);
    }).toList();
    await _cache.deleteAll(old);
  }

  // ---------------- Тохиргоо ----------------
  String get units => _settings.get('units') ?? 'metric';
  Future<void> setUnits(String u) => _settings.put('units', u);

  City? get lastCity {
    final s = _settings.get('lastCity');
    return s == null ? null : City.fromJson(_decode(s));
  }

  Future<void> setLastCity(City c) => _settings.put('lastCity', jsonEncode(c.toJson()));

  int get favoritesCount => _favorites.length;
  int get historyCount => _history.length;
}
