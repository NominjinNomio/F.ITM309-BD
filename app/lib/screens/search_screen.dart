import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/weather.dart';
import '../providers/app_state.dart';

/// Хот хайх дэлгэц (хайлтын түүхтэй)
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<City> _results = [];
  bool _searching = false;
  String? _error;
  int _requestId = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String q) {
    _debounce?.cancel();
    setState(() {}); // цэвэрлэх товчийг шинэчлэх
    if (q.trim().length < 2) {
      setState(() {
        _results = [];
        _error = null;
        _searching = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () => _search(q.trim()));
  }

  Future<void> _search(String q) async {
    final id = ++_requestId;
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final r = await context.read<AppState>().searchCities(q);
      if (!mounted || id != _requestId) return;
      setState(() {
        _results = r;
        _searching = false;
      });
    } catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _error = '$e';
        _searching = false;
      });
    }
  }

  void _open(City c) {
    context.read<AppState>().selectCity(c);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final showHistory = _controller.text.trim().length < 2;

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: _onChanged,
          onSubmitted: (q) {
            if (q.trim().length >= 2) _search(q.trim());
          },
          decoration: InputDecoration(
            hintText: 'Хот хайх... (жишээ: Дархан, Tokyo)',
            border: InputBorder.none,
            suffixIcon: _controller.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _controller.clear();
                      _onChanged('');
                    },
                  ),
          ),
        ),
      ),
      body: Column(children: [
        if (_searching) const LinearProgressIndicator(),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        Expanded(
          child: showHistory ? _history(s) : _resultList(),
        ),
      ]),
    );
  }

  Widget _resultList() {
    if (!_searching && _results.isEmpty && _error == null) {
      return const Center(child: Text('Хот олдсонгүй'));
    }
    return ListView.separated(
      itemCount: _results.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final c = _results[i];
        return ListTile(
          leading: const Icon(Icons.location_city),
          title: Text(c.name),
          subtitle: c.subtitle.isEmpty ? null : Text(c.subtitle),
          trailing: Text('${c.lat.toStringAsFixed(2)}, ${c.lon.toStringAsFixed(2)}',
              style: Theme.of(context).textTheme.bodySmall),
          onTap: () => _open(c),
        );
      },
    );
  }

  Widget _history(AppState s) {
    if (s.history.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text('Хотын нэрээ монгол эсвэл англиар бичиж хайна уу.', textAlign: TextAlign.center),
        ),
      );
    }
    return ListView(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
        child: Row(children: [
          Text('Сүүлд үзсэн', style: Theme.of(context).textTheme.titleSmall),
          const Spacer(),
          TextButton(onPressed: s.clearHistory, child: const Text('Цэвэрлэх')),
        ]),
      ),
      for (final c in s.history)
        ListTile(
          leading: const Icon(Icons.history),
          title: Text(c.name),
          subtitle: c.country.isEmpty ? null : Text(c.country),
          onTap: () => _open(c),
        ),
    ]);
  }
}
