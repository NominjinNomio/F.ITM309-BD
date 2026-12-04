import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Тохиргоо')),
      body: ListView(
        children: [
          const _Section('Нэгж'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'metric', label: Text('°C, м/с'), icon: Icon(Icons.thermostat)),
                ButtonSegment(value: 'imperial', label: Text('°F, mph'), icon: Icon(Icons.thermostat_auto)),
              ],
              selected: {s.units},
              onSelectionChanged: (v) => s.setUnits(v.first),
            ),
          ),
          const _Section('Өгөгдөл'),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Хайлтын түүх цэвэрлэх'),
            subtitle: Text('${s.history.length} хот'),
            onTap: s.history.isEmpty
                ? null
                : () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Түүх цэвэрлэх үү?'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Үгүй')),
                          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Тийм')),
                        ],
                      ),
                    );
                    if (ok == true) await s.clearHistory();
                  },
          ),
          ListTile(
            leading: const Icon(Icons.star_outline),
            title: const Text('Хадгалсан хотууд'),
            subtitle: Text('${s.favorites.length} хот'),
          ),
          const _Section('Систем'),
          const ListTile(
            leading: Icon(Icons.storage_outlined),
            title: Text('Өгөгдлийн сан'),
            subtitle: Text('Hive (NoSQL) — утсан дотор хадгална'),
          ),
          const ListTile(
            leading: Icon(Icons.cloud_outlined),
            title: Text('Цаг агаарын эх сурвалж'),
            subtitle: Text('Open-Meteo.com'),
          ),
          const _Section('Тухай'),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Цаг агаар v1.0.0'),
            subtitle: Text('F.ITM309 Мобайл технологи — бие даалтын ажил'),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String text;
  const _Section(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Text(text,
            style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600)),
      );
}
