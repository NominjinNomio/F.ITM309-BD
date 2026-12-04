import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../utils/weather_style.dart';
import '../widgets/weather_widgets.dart';
import 'search_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final w = s.weather;
    final city = s.city;
    final colors = w == null
        ? const [Color(0xFF1E88E5), Color(0xFF64B5F6)]
        : backgroundGradient(w.current.code, isDay: w.current.isDay);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 600),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors),
      ),
      child: SafeArea(
        child: Column(
          children: [
            _TopBar(state: s),
            Expanded(
              child: RefreshIndicator(
                onRefresh: s.refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    if (s.error != null) _ErrorBanner(message: s.error!, onRetry: s.refresh),
                    if (w == null && s.loading)
                      const Padding(
                        padding: EdgeInsets.only(top: 160),
                        child: Center(child: CircularProgressIndicator(color: Colors.white)),
                      ),
                    if (w != null && city != null) ...[
                      CurrentHeader(city: city, w: w),
                      HourlyStrip(hours: w.hourly),
                      DailyList(days: w.daily),
                      const SizedBox(height: 6),
                      DetailsGrid(w: w),
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Center(
                          child: Text(
                            'Шинэчилсэн: ${_hhmm(w.fetchedAt)} · Эх сурвалж: Open-Meteo',
                            style: const TextStyle(color: Colors.white60, fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _hhmm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

class _TopBar extends StatelessWidget {
  final AppState state;
  const _TopBar({required this.state});

  @override
  Widget build(BuildContext context) {
    final city = state.city;
    final fav = city != null && !city.isCurrentLocation && state.isFavorite(city);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Миний байршил',
            icon: const Icon(Icons.my_location, color: Colors.white),
            onPressed: () => state.useMyLocation(),
          ),
          const Spacer(),
          if (state.loading && state.weather != null)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
            ),
          if (city != null && !city.isCurrentLocation)
            IconButton(
              tooltip: fav ? 'Хадгалснаас хасах' : 'Хадгалах',
              icon: Icon(fav ? Icons.star : Icons.star_border, color: fav ? Colors.amber : Colors.white),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                try {
                  final added = await state.toggleFavorite(city);
                  messenger.showSnackBar(SnackBar(
                    content: Text(added ? '${city.name} хадгалагдлаа' : '${city.name} хасагдлаа'),
                    duration: const Duration(seconds: 2),
                  ));
                } catch (e) {
                  messenger.showSnackBar(SnackBar(content: Text('$e')));
                }
              },
            ),
          IconButton(
            tooltip: 'Хот хайх',
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen())),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;
  const _ErrorBanner({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Row(children: [
        const Icon(Icons.cloud_off, color: Colors.white),
        const SizedBox(width: 12),
        Expanded(child: Text(message, style: const TextStyle(color: Colors.white))),
        TextButton(onPressed: onRetry, child: const Text('Дахин', style: TextStyle(color: Colors.white))),
      ]),
    );
  }
}
