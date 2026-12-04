import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/weather.dart';
import '../providers/app_state.dart';
import '../utils/weather_style.dart';
import 'search_screen.dart';

/// Хадгалсан хотууд — бүрийнх нь одоогийн температурыг харуулна
class FavoritesScreen extends StatelessWidget {
  final VoidCallback onOpenCity;
  const FavoritesScreen({super.key, required this.onOpenCity});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Хадгалсан хотууд'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Хот нэмэх',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen())),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: s.loadFavorites,
        child: s.favorites.isEmpty
            ? ListView(children: const [
                SizedBox(height: 120),
                Icon(Icons.star_border, size: 64, color: Colors.grey),
                SizedBox(height: 12),
                Center(child: Text('Хадгалсан хот алга')),
                SizedBox(height: 4),
                Center(child: Text('Нүүр дэлгэцийн ☆ товчоор хот хадгална', style: TextStyle(color: Colors.grey))),
              ])
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: s.favorites.length,
                itemBuilder: (_, i) => _FavoriteTile(
                  key: ValueKey('${s.favorites[i].id}-${s.units}'), // нэгж солигдоход дахин ачаална
                  city: s.favorites[i],
                  onTap: () {
                    s.selectCity(s.favorites[i]);
                    onOpenCity();
                  },
                ),
              ),
      ),
    );
  }
}

class _FavoriteTile extends StatefulWidget {
  final City city;
  final VoidCallback onTap;
  const _FavoriteTile({super.key, required this.city, required this.onTap});

  @override
  State<_FavoriteTile> createState() => _FavoriteTileState();
}

class _FavoriteTileState extends State<_FavoriteTile> {
  int? _code;
  double? _temp, _max, _min;
  bool _isDay = true;
  String _desc = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = context.read<AppState>();
    try {
      final w = await s.weatherFor(widget.city);
      if (!mounted) return;
      setState(() {
        _code = w.current.code;
        _temp = w.current.temp;
        _isDay = w.current.isDay;
        _desc = w.current.description;
        _max = w.today?.max;
        _min = w.today?.min;
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final colors = _code == null
        ? const [Color(0xFF78909C), Color(0xFFB0BEC5)]
        : backgroundGradient(_code!, isDay: _isDay);
    return Dismissible(
      key: ValueKey('dismiss-${widget.city.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        margin: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(20)),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) async {
        final messenger = ScaffoldMessenger.of(context);
        try {
          await context.read<AppState>().removeFavorite(widget.city);
          messenger.showSnackBar(SnackBar(content: Text('${widget.city.name} хасагдлаа')));
        } catch (e) {
          messenger.showSnackBar(SnackBar(content: Text('$e')));
        }
      },
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(colors: colors),
          ),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.city.name,
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600)),
                if (widget.city.subtitle.isNotEmpty)
                  Text(widget.city.subtitle, style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 10),
                Text(_desc, style: const TextStyle(color: Colors.white)),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Row(children: [
                if (_code != null) Icon(weatherIcon(_code!, isDay: _isDay), color: iconColor(_code!, isDay: _isDay)),
                const SizedBox(width: 6),
                Text(_temp == null ? '--' : temp(_temp!),
                    style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w300)),
              ]),
              if (_max != null && _min != null)
                Text('Д:${temp(_max!)}  Б:${temp(_min!)}', style: const TextStyle(color: Colors.white70)),
            ]),
          ]),
        ),
      ),
    );
  }
}
