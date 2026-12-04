double? _d(dynamic v) => v == null ? null : (v as num).toDouble();
int _i(dynamic v, [int fallback = 0]) => v == null ? fallback : (v as num).toInt();

/// Хот / байршил
class City {
  final String? id; // Хадгалсан хотын ID (favorites)
  final String name;
  final String country;
  final String admin1;
  final double lat;
  final double lon;
  final bool isCurrentLocation;

  const City({
    this.id,
    required this.name,
    this.country = '',
    this.admin1 = '',
    required this.lat,
    required this.lon,
    this.isCurrentLocation = false,
  });

  factory City.fromJson(Map<String, dynamic> j) => City(
        id: j['id'] as String?,
        name: (j['name'] ?? '') as String,
        country: (j['country'] ?? '') as String,
        admin1: (j['admin1'] ?? '') as String,
        lat: _d(j['lat'])!,
        lon: _d(j['lon'])!,
        isCurrentLocation: j['isCurrentLocation'] == true,
      );

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'name': name,
        'country': country,
        'admin1': admin1,
        'lat': lat,
        'lon': lon,
        'isCurrentLocation': isCurrentLocation,
      };

  City copyWith({String? id}) => City(
        id: id ?? this.id,
        name: name,
        country: country,
        admin1: admin1,
        lat: lat,
        lon: lon,
        isCurrentLocation: isCurrentLocation,
      );

  String get subtitle => [admin1, country].where((s) => s.isNotEmpty && s != name).join(', ');

  /// Нэр+улс эсвэл ойролцоо координатаар ижил хот эсэх
  bool sameAs(City o) =>
      (name == o.name && country == o.country) ||
      ((lat - o.lat).abs() < 0.01 && (lon - o.lon).abs() < 0.01);
}

class CurrentWeather {
  final String time;
  final double temp;
  final double? feelsLike;
  final int humidity;
  final double? pressure;
  final double? windSpeed;
  final String? windDir;
  final double? windDeg;
  final double? precipitation;
  final double? visibility;
  final int code;
  final bool isDay;
  final String description;

  CurrentWeather.fromJson(Map<String, dynamic> j)
      : time = (j['time'] ?? '') as String,
        temp = _d(j['temp']) ?? 0,
        feelsLike = _d(j['feelsLike']),
        humidity = _i(j['humidity']),
        pressure = _d(j['pressure']),
        windSpeed = _d(j['windSpeed']),
        windDir = j['windDir'] as String?,
        windDeg = _d(j['windDeg']),
        precipitation = _d(j['precipitation']),
        visibility = _d(j['visibility']),
        code = _i(j['code']),
        isDay = j['isDay'] == true,
        description = (j['description'] ?? '') as String;
}

class HourlyForecast {
  final String time;
  final double temp;
  final int code;
  final int precipProb;
  final bool isDay;

  HourlyForecast.fromJson(Map<String, dynamic> j)
      : time = j['time'] as String,
        temp = _d(j['temp']) ?? 0,
        code = _i(j['code']),
        precipProb = _i(j['precipProb']),
        isDay = j['isDay'] == true;
}

class DailyForecast {
  final String date;
  final double max;
  final double min;
  final int code;
  final String description;
  final String? sunrise;
  final String? sunset;
  final double? uvIndex;
  final double? precipSum;
  final int precipProb;
  final double? windMax;

  DailyForecast.fromJson(Map<String, dynamic> j)
      : date = j['date'] as String,
        max = _d(j['max']) ?? 0,
        min = _d(j['min']) ?? 0,
        code = _i(j['code']),
        description = (j['description'] ?? '') as String,
        sunrise = j['sunrise'] as String?,
        sunset = j['sunset'] as String?,
        uvIndex = _d(j['uvIndex']),
        precipSum = _d(j['precipSum']),
        precipProb = _i(j['precipProb']),
        windMax = _d(j['windMax']);
}

class WeatherData {
  final String timezone;
  final String tempUnit;
  final String windUnit;
  final CurrentWeather current;
  final List<HourlyForecast> hourly;
  final List<DailyForecast> daily;
  final DateTime fetchedAt;

  WeatherData({
    required this.timezone,
    required this.tempUnit,
    required this.windUnit,
    required this.current,
    required this.hourly,
    required this.daily,
    required this.fetchedAt,
  });

  factory WeatherData.fromJson(Map<String, dynamic> j) {
    final units = (j['units'] ?? {}) as Map<String, dynamic>;
    return WeatherData(
      timezone: (j['timezone'] ?? '') as String,
      tempUnit: (units['temp'] ?? '°C') as String,
      windUnit: (units['wind'] ?? 'м/с') as String,
      current: CurrentWeather.fromJson(j['current'] as Map<String, dynamic>),
      hourly: ((j['hourly'] ?? []) as List).map((e) => HourlyForecast.fromJson(e as Map<String, dynamic>)).toList(),
      daily: ((j['daily'] ?? []) as List).map((e) => DailyForecast.fromJson(e as Map<String, dynamic>)).toList(),
      fetchedAt: DateTime.tryParse((j['fetchedAt'] ?? '') as String) ?? DateTime.now(),
    );
  }

  DailyForecast? get today => daily.isEmpty ? null : daily.first;
}
