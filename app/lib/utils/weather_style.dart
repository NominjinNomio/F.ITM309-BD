import 'package:flutter/material.dart';

/// WMO кодоор дүрс, өнгө, арын градиент сонгох
enum WeatherKind { clear, partly, cloudy, fog, drizzle, rain, snow, storm }

WeatherKind kindOf(int code) {
  if (code == 0) return WeatherKind.clear;
  if (code <= 2) return WeatherKind.partly;
  if (code == 3) return WeatherKind.cloudy;
  if (code == 45 || code == 48) return WeatherKind.fog;
  if (code >= 51 && code <= 57) return WeatherKind.drizzle;
  if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) return WeatherKind.rain;
  if ((code >= 71 && code <= 77) || code == 85 || code == 86) return WeatherKind.snow;
  if (code >= 95) return WeatherKind.storm;
  return WeatherKind.cloudy;
}

IconData weatherIcon(int code, {bool isDay = true}) {
  switch (kindOf(code)) {
    case WeatherKind.clear:
      return isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round;
    case WeatherKind.partly:
      return isDay ? Icons.wb_cloudy_outlined : Icons.nights_stay_outlined;
    case WeatherKind.cloudy:
      return Icons.cloud_rounded;
    case WeatherKind.fog:
      return Icons.foggy;
    case WeatherKind.drizzle:
      return Icons.grain_rounded;
    case WeatherKind.rain:
      return Icons.water_drop_rounded;
    case WeatherKind.snow:
      return Icons.ac_unit_rounded;
    case WeatherKind.storm:
      return Icons.thunderstorm_rounded;
  }
}

Color iconColor(int code, {bool isDay = true}) {
  switch (kindOf(code)) {
    case WeatherKind.clear:
      return isDay ? const Color(0xFFFFD54F) : const Color(0xFFE0E6FF);
    case WeatherKind.partly:
      return isDay ? const Color(0xFFFFE082) : const Color(0xFFCFD8DC);
    case WeatherKind.rain:
    case WeatherKind.drizzle:
      return const Color(0xFF81D4FA);
    case WeatherKind.snow:
      return const Color(0xFFE1F5FE);
    case WeatherKind.storm:
      return const Color(0xFFFFCA28);
    default:
      return const Color(0xFFECEFF1);
  }
}

List<Color> backgroundGradient(int code, {bool isDay = true}) {
  if (!isDay) {
    switch (kindOf(code)) {
      case WeatherKind.clear:
      case WeatherKind.partly:
        return const [Color(0xFF0B1033), Color(0xFF283593)];
      case WeatherKind.storm:
        return const [Color(0xFF1A1029), Color(0xFF3A2A55)];
      default:
        return const [Color(0xFF1C2331), Color(0xFF37474F)];
    }
  }
  switch (kindOf(code)) {
    case WeatherKind.clear:
      return const [Color(0xFF1E88E5), Color(0xFF64B5F6)];
    case WeatherKind.partly:
      return const [Color(0xFF3F7CC4), Color(0xFF90B4DC)];
    case WeatherKind.cloudy:
    case WeatherKind.fog:
      return const [Color(0xFF546E7A), Color(0xFF90A4AE)];
    case WeatherKind.drizzle:
    case WeatherKind.rain:
      return const [Color(0xFF37474F), Color(0xFF607D8B)];
    case WeatherKind.snow:
      return const [Color(0xFF5C7FA3), Color(0xFFB0C4DE)];
    case WeatherKind.storm:
      return const [Color(0xFF2E2440), Color(0xFF5E4B7A)];
  }
}

// ---------- Огноо, цаг (монгол) ----------
const _weekdays = ['Даваа', 'Мягмар', 'Лхагва', 'Пүрэв', 'Баасан', 'Бямба', 'Ням'];

/// "2026-11-29T17:00" → "17:00"
String hourLabel(String iso) => iso.length >= 16 ? iso.substring(11, 16) : iso;

/// 0 → Өнөөдөр, 1 → Маргааш, бусад → гараг
String dayLabel(String date, int index) {
  if (index == 0) return 'Өнөөдөр';
  if (index == 1) return 'Маргааш';
  final d = DateTime.tryParse(date);
  return d == null ? date : _weekdays[d.weekday - 1];
}

/// "2026-11-29" → "11/29"
String shortDate(String date) => date.length >= 10 ? '${date.substring(5, 7)}/${date.substring(8, 10)}' : date;

String temp(double v) => '${v.round()}°';

String uvLabel(double? uv) {
  if (uv == null) return '-';
  if (uv < 3) return '${uv.toStringAsFixed(1)} · Бага';
  if (uv < 6) return '${uv.toStringAsFixed(1)} · Дунд';
  if (uv < 8) return '${uv.toStringAsFixed(1)} · Өндөр';
  return '${uv.toStringAsFixed(1)} · Маш өндөр';
}
