import 'package:flutter_test/flutter_test.dart';
import 'package:tsag_agaar/models/weather.dart';
import 'package:tsag_agaar/services/weather_service.dart';
import 'package:tsag_agaar/utils/weather_style.dart';
import 'package:tsag_agaar/utils/wmo.dart';

void main() {
  test('WMO код → монгол тайлбар, салхины чиг', () {
    expect(describeWmo(71), 'Бага зэргийн цас');
    expect(describeWmo(1234), 'Тодорхойгүй');
    expect(windDirection(290), 'Баруун');
    expect(windDirection(0), 'Хойд');
    expect(windDirection(null), isNull);
  });

  test('Open-Meteo хариуг хөрвүүлэх', () {
    final hours = List.generate(48, (i) => '2026-11-29T${(i % 24).toString().padLeft(2, '0')}:00');
    final raw = <String, dynamic>{
      'timezone': 'Asia/Ulaanbaatar',
      'current': {'time': '2026-11-29T17:30', 'temperature_2m': -18.4, 'weather_code': 71, 'is_day': 0, 'wind_direction_10m': 290},
      'hourly': {
        'time': hours,
        'temperature_2m': List.generate(48, (i) => -18.0),
        'weather_code': List.generate(48, (i) => 3),
        'precipitation_probability': List.generate(48, (i) => 10),
        'is_day': List.generate(48, (i) => 0),
      },
      'daily': {
        'time': ['2026-11-29'],
        'weather_code': [71],
        'temperature_2m_max': [-12],
        'temperature_2m_min': [-24],
      },
    };
    final w = WeatherData.fromJson(normalizeForecast(raw, 'metric'));
    expect(w.current.temp, -18.4);
    expect(w.current.description, 'Бага зэргийн цас');
    expect(w.current.windDir, 'Баруун');
    expect(w.hourly.length, 24);
    expect(w.hourly.first.time, '2026-11-29T17:00');
    expect(w.daily.single.description, 'Бага зэргийн цас');
    expect(w.tempUnit, '°C');
  });

  test('WMO код ангилал', () {
    expect(kindOf(0), WeatherKind.clear);
    expect(kindOf(2), WeatherKind.partly);
    expect(kindOf(45), WeatherKind.fog);
    expect(kindOf(63), WeatherKind.rain);
    expect(kindOf(81), WeatherKind.rain);
    expect(kindOf(73), WeatherKind.snow);
    expect(kindOf(95), WeatherKind.storm);
  });

  test('Огноо, цагийн шошго', () {
    expect(hourLabel('2026-11-29T17:00'), '17:00');
    expect(dayLabel('2026-11-29', 0), 'Өнөөдөр');
    expect(dayLabel('2026-11-30', 1), 'Маргааш');
    expect(dayLabel('2026-12-01', 2), 'Мягмар');
    expect(temp(-18.4), '-18°');
  });

  test('Backend JSON-г задлах', () {
    final w = WeatherData.fromJson({
      'timezone': 'Asia/Ulaanbaatar',
      'units': {'temp': '°C', 'wind': 'м/с'},
      'current': {'time': '2026-11-29T17:30', 'temp': -18, 'humidity': 70, 'code': 71, 'isDay': false, 'description': 'Цас'},
      'hourly': [
        {'time': '2026-11-29T17:00', 'temp': -18.2, 'code': 3, 'precipProb': 10, 'isDay': false}
      ],
      'daily': [
        {'date': '2026-11-29', 'max': -12, 'min': -24, 'code': 71, 'precipProb': 40}
      ],
    });
    expect(w.current.temp, -18.0);
    expect(w.hourly.single.temp, -18.2);
    expect(w.today!.min, -24.0);
  });

  test('Ижил хот таних', () {
    const a = City(name: 'Дархан', country: 'Монгол', lat: 49.48, lon: 105.96);
    const b = City(name: 'Darkhan', country: 'Mongolia', lat: 49.4867, lon: 105.9228);
    const c = City(name: 'Эрдэнэт', country: 'Монгол', lat: 49.03, lon: 104.08);
    expect(a.sameAs(b), isFalse); // 0.037° зөрүү
    expect(a.sameAs(a.copyWith(id: 'x')), isTrue);
    expect(a.sameAs(c), isFalse);
  });
}
