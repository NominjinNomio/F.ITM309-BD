import 'package:flutter/material.dart';

import '../models/weather.dart';
import '../utils/weather_style.dart';

/// Хагас тунгалаг "шил" карт
class GlassCard extends StatelessWidget {
  final Widget child;
  final String? title;
  final IconData? icon;
  final EdgeInsets padding;

  const GlassCard({super.key, required this.child, this.title, this.icon, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(children: [
              if (icon != null) Icon(icon, size: 16, color: Colors.white70),
              if (icon != null) const SizedBox(width: 6),
              Text(title!.toUpperCase(),
                  style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.8)),
            ]),
            const SizedBox(height: 4),
            Divider(color: Colors.white.withOpacity(0.2)),
          ],
          child,
        ],
      ),
    );
  }
}

/// Одоогийн цаг агаарын том хэсэг
class CurrentHeader extends StatelessWidget {
  final City city;
  final WeatherData w;
  const CurrentHeader({super.key, required this.city, required this.w});

  @override
  Widget build(BuildContext context) {
    final c = w.current;
    final today = w.today;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Column(
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (city.isCurrentLocation) const Icon(Icons.near_me, color: Colors.white, size: 20),
            if (city.isCurrentLocation) const SizedBox(width: 6),
            Flexible(
              child: Text(city.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w500)),
            ),
          ]),
          if (city.subtitle.isNotEmpty)
            Text(city.subtitle, style: const TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 12),
          Icon(weatherIcon(c.code, isDay: c.isDay), size: 84, color: iconColor(c.code, isDay: c.isDay)),
          Text(temp(c.temp),
              style: const TextStyle(color: Colors.white, fontSize: 88, fontWeight: FontWeight.w200, height: 1.05)),
          Text(c.description, style: const TextStyle(color: Colors.white, fontSize: 20)),
          const SizedBox(height: 6),
          if (today != null)
            Text('Дээд: ${temp(today.max)}   Доод: ${temp(today.min)}',
                style: const TextStyle(color: Colors.white, fontSize: 16)),
          if (c.feelsLike != null)
            Text('Мэдрэгдэх: ${temp(c.feelsLike!)}', style: const TextStyle(color: Colors.white70, fontSize: 14)),
        ],
      ),
    );
  }
}

/// 24 цагийн таамаг (хэвтээ гүйлгэх)
class HourlyStrip extends StatelessWidget {
  final List<HourlyForecast> hours;
  const HourlyStrip({super.key, required this.hours});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      title: '24 цагийн таамаг',
      icon: Icons.schedule,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: SizedBox(
        height: 112,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: hours.length,
          separatorBuilder: (_, __) => const SizedBox(width: 18),
          itemBuilder: (_, i) {
            final h = hours[i];
            return Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(i == 0 ? 'Одоо' : hourLabel(h.time),
                    style: TextStyle(color: Colors.white, fontWeight: i == 0 ? FontWeight.bold : FontWeight.normal)),
                Icon(weatherIcon(h.code, isDay: h.isDay), color: iconColor(h.code, isDay: h.isDay), size: 28),
                Text(h.precipProb >= 20 ? '${h.precipProb}%' : '',
                    style: const TextStyle(color: Color(0xFF81D4FA), fontSize: 11)),
                Text(temp(h.temp), style: const TextStyle(color: Colors.white, fontSize: 17)),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 7 хоногийн таамаг, доод-дээд температурын зурвастай
class DailyList extends StatelessWidget {
  final List<DailyForecast> days;
  const DailyList({super.key, required this.days});

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) return const SizedBox.shrink();
    final lo = days.map((d) => d.min).reduce((a, b) => a < b ? a : b);
    final hi = days.map((d) => d.max).reduce((a, b) => a > b ? a : b);
    final span = (hi - lo) == 0 ? 1.0 : hi - lo;

    return GlassCard(
      title: '7 хоногийн таамаг',
      icon: Icons.calendar_month,
      child: Column(
        children: [
          for (var i = 0; i < days.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(children: [
                SizedBox(
                  width: 78,
                  child: Text(dayLabel(days[i].date, i),
                      style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500)),
                ),
                SizedBox(
                  width: 48,
                  child: Column(children: [
                    Icon(weatherIcon(days[i].code), color: iconColor(days[i].code), size: 24),
                    if (days[i].precipProb >= 20)
                      Text('${days[i].precipProb}%', style: const TextStyle(color: Color(0xFF81D4FA), fontSize: 10)),
                  ]),
                ),
                SizedBox(
                  width: 38,
                  child: Text(temp(days[i].min),
                      textAlign: TextAlign.right, style: const TextStyle(color: Colors.white70, fontSize: 15)),
                ),
                const SizedBox(width: 10),
                Expanded(child: _RangeBar(start: (days[i].min - lo) / span, end: (days[i].max - lo) / span)),
                const SizedBox(width: 10),
                SizedBox(
                  width: 38,
                  child: Text(temp(days[i].max), style: const TextStyle(color: Colors.white, fontSize: 15)),
                ),
              ]),
            ),
        ],
      ),
    );
  }
}

class _RangeBar extends StatelessWidget {
  final double start, end; // 0..1
  const _RangeBar({required this.start, required this.end});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, box) {
      final w = box.maxWidth;
      return Container(
        height: 5,
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
        child: Stack(children: [
          Positioned(
            left: w * start,
            width: (w * (end - start)).clamp(5.0, w < 5 ? 5.0 : w).toDouble(),
            top: 0,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                gradient: const LinearGradient(colors: [Color(0xFF81D4FA), Color(0xFFFFB74D)]),
              ),
            ),
          ),
        ]),
      );
    });
  }
}

/// Дэлгэрэнгүй мэдээллийн хүснэгт (чийгшил, салхи, даралт ...)
class DetailsGrid extends StatelessWidget {
  final WeatherData w;
  const DetailsGrid({super.key, required this.w});

  @override
  Widget build(BuildContext context) {
    final c = w.current;
    final t = w.today;
    final items = <_Detail>[
      _Detail(Icons.water_drop_outlined, 'Чийгшил', '${c.humidity}%'),
      _Detail(Icons.air, 'Салхи',
          c.windSpeed == null ? '-' : '${c.windSpeed!.toStringAsFixed(1)} ${w.windUnit}${c.windDir != null ? '\n${c.windDir}' : ''}'),
      _Detail(Icons.speed, 'Агаарын даралт', c.pressure == null ? '-' : '${c.pressure!.round()} гПа'),
      _Detail(Icons.wb_sunny_outlined, 'Хэт ягаан туяа', uvLabel(t?.uvIndex)),
      _Detail(Icons.wb_twilight, 'Нар мандах', t?.sunrise == null ? '-' : hourLabel(t!.sunrise!)),
      _Detail(Icons.nights_stay_outlined, 'Нар жаргах', t?.sunset == null ? '-' : hourLabel(t!.sunset!)),
      _Detail(Icons.visibility_outlined, 'Үзэгдэх орчин',
          c.visibility == null ? '-' : '${(c.visibility! / 1000).toStringAsFixed(c.visibility! < 10000 ? 1 : 0)} км'),
      _Detail(Icons.umbrella_outlined, 'Хур тунадас (өнөөдөр)',
          t?.precipSum == null ? '-' : '${t!.precipSum!.toStringAsFixed(1)} мм'),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1.4,
        children: [
          for (final d in items)
            Container(
              margin: const EdgeInsets.all(6),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.14),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withOpacity(0.18)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(d.icon, size: 16, color: Colors.white70),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(d.label,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    ),
                  ]),
                  const Spacer(),
                  Text(d.value,
                      maxLines: 2,
                      style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Detail {
  final IconData icon;
  final String label;
  final String value;
  _Detail(this.icon, this.label, this.value);
}
