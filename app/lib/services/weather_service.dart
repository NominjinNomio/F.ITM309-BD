import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/weather.dart';
import '../utils/wmo.dart';

class WeatherException implements Exception {
  final String message;
  WeatherException(this.message);
  @override
  String toString() => message;
}

/// Open-Meteo (үнэгүй, API түлхүүргүй) руу аппаас шууд хандана. Сервер шаардлагагүй.
class WeatherService {
  static const _forecastUrl = 'https://api.open-meteo.com/v1/forecast';
  static const _geocodeUrl = 'https://geocoding-api.open-meteo.com/v1/search';

  final http.Client _client;
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    http.Response res;
    try {
      res = await _client.get(uri).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw WeatherException('Цаг агаарын үйлчилгээ хариу өгсөнгүй. Дахин оролдоно уу.');
    } catch (_) {
      throw WeatherException('Интернэтэд холбогдож чадсангүй. Холболтоо шалгана уу.');
    }
    if (res.statusCode != 200) {
      throw WeatherException('Цаг агаарын үйлчилгээ алдаа буцаалаа (${res.statusCode})');
    }
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }

  /// Хот хайх (монгол, англи нэрээр)
  Future<List<City>> searchCities(String query) async {
    final uri = Uri.parse(_geocodeUrl).replace(queryParameters: {
      'name': query,
      'count': '10',
      'language': 'mn',
      'format': 'json',
    });
    final j = await _getJson(uri);
    final results = (j['results'] as List?) ?? const [];
    return results.map((e) {
      final r = e as Map<String, dynamic>;
      return City(
        name: (r['name'] ?? '') as String,
        country: (r['country'] ?? '') as String,
        admin1: (r['admin1'] ?? '') as String,
        lat: (r['latitude'] as num).toDouble(),
        lon: (r['longitude'] as num).toDouble(),
      );
    }).toList();
  }

  /// Цаг агаарын таамаг. WeatherData.fromJson-д тохирох Map буцаана (кэшлэхэд хялбар).
  Future<Map<String, dynamic>> fetchForecast(double lat, double lon, {String units = 'metric'}) async {
    final q = <String, String>{
      'latitude': lat.toString(),
      'longitude': lon.toString(),
      'current': 'temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,'
          'weather_code,pressure_msl,wind_speed_10m,wind_direction_10m,visibility',
      'hourly': 'temperature_2m,weather_code,precipitation_probability,is_day',
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max,'
          'precipitation_sum,precipitation_probability_max,wind_speed_10m_max',
      'timezone': 'auto',
      'forecast_days': '7',
      if (units == 'imperial') 'temperature_unit': 'fahrenheit',
      'wind_speed_unit': units == 'imperial' ? 'mph' : 'ms',
    };
    final raw = await _getJson(Uri.parse(_forecastUrl).replace(queryParameters: q));
    return normalizeForecast(raw, units);
  }
}

dynamic _at(List list, int i) => i < list.length ? list[i] : null;

/// Open-Meteo-гийн хариуг аппын бүтэц рүү хөрвүүлнэ
Map<String, dynamic> normalizeForecast(Map<String, dynamic> raw, String units) {
  final c = (raw['current'] as Map<String, dynamic>?) ?? const {};
  final h = (raw['hourly'] as Map<String, dynamic>?) ?? const {};
  final d = (raw['daily'] as Map<String, dynamic>?) ?? const {};
  List l(Map<String, dynamic> m, String k) => (m[k] as List?) ?? const [];

  // Одоогийн цагаас эхлэн 24 цаг
  final hTime = l(h, 'time').cast<String>();
  final now = (c['time'] ?? '') as String;
  final nowHour = now.length >= 13 ? now.substring(0, 13) : now;
  var start = hTime.indexWhere((t) => (t.length >= 13 ? t.substring(0, 13) : t).compareTo(nowHour) >= 0);
  if (start < 0) start = 0;
  final hourly = <Map<String, dynamic>>[];
  for (var i = start; i < hTime.length && i < start + 24; i++) {
    hourly.add({
      'time': hTime[i],
      'temp': _at(l(h, 'temperature_2m'), i),
      'code': _at(l(h, 'weather_code'), i),
      'precipProb': _at(l(h, 'precipitation_probability'), i) ?? 0,
      'isDay': _at(l(h, 'is_day'), i) == 1,
    });
  }

  final dTime = l(d, 'time');
  final daily = <Map<String, dynamic>>[];
  for (var i = 0; i < dTime.length; i++) {
    final code = _at(l(d, 'weather_code'), i) as num?;
    daily.add({
      'date': dTime[i],
      'max': _at(l(d, 'temperature_2m_max'), i),
      'min': _at(l(d, 'temperature_2m_min'), i),
      'code': code,
      'description': describeWmo(code?.toInt()),
      'sunrise': _at(l(d, 'sunrise'), i),
      'sunset': _at(l(d, 'sunset'), i),
      'uvIndex': _at(l(d, 'uv_index_max'), i),
      'precipSum': _at(l(d, 'precipitation_sum'), i),
      'precipProb': _at(l(d, 'precipitation_probability_max'), i) ?? 0,
      'windMax': _at(l(d, 'wind_speed_10m_max'), i),
    });
  }

  final code = c['weather_code'] as num?;
  return {
    'timezone': raw['timezone'],
    'fetchedAt': DateTime.now().toIso8601String(),
    'units': {
      'temp': units == 'imperial' ? '°F' : '°C',
      'wind': units == 'imperial' ? 'mph' : 'м/с',
    },
    'current': {
      'time': c['time'],
      'temp': c['temperature_2m'],
      'feelsLike': c['apparent_temperature'],
      'humidity': c['relative_humidity_2m'],
      'pressure': c['pressure_msl'],
      'windSpeed': c['wind_speed_10m'],
      'windDeg': c['wind_direction_10m'],
      'windDir': windDirection(c['wind_direction_10m'] as num?),
      'precipitation': c['precipitation'],
      'visibility': c['visibility'],
      'code': code,
      'isDay': c['is_day'] == 1,
      'description': describeWmo(code?.toInt()),
    },
    'hourly': hourly,
    'daily': daily,
  };
}
