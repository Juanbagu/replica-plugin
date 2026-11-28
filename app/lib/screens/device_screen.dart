import 'dart:async';
import 'package:flutter/material.dart';
import '../traccar.dart';
import '../models.dart';
import 'history_screen.dart';
import 'install_screen.dart';
import 'tech_sheet_screen.dart';
import 'share_screen.dart';

class DeviceScreen extends StatefulWidget {
  final Traccar api;
  final Device device;
  const DeviceScreen({super.key, required this.api, required this.device});
  @override
  State<DeviceScreen> createState() => _DeviceScreenState();
}

class _DeviceScreenState extends State<DeviceScreen> {
  Pos? _p;
  String? _err;
  Timer? _timer;
  String _freq = '30 s';

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final m = await widget.api.positionsFor([widget.device.id]);
      if (mounted) setState(() => _p = m[widget.device.id]);
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.device;
    final p = _p;
    const freqCmd = {
      '10 s': 'TIMER,10#',
      '30 s': 'TIMER,30#',
      '1 min': 'TIMER,60#',
      '5 min': 'TIMER,300#',
    };
    return Scaffold(
      appBar: AppBar(title: Text(d.name.isEmpty ? d.uniqueId : d.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Cobertura GPS / GSM por separado
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Cobertura',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text('GPS: ${p == null ? '—' : (p.valid ? '${p.sats ?? '?'} satélites' : 'sin señal GPS')}'),
                  Text('GSM: ${p?.attr['rssi'] != null ? 'señal ${p!.attr['rssi']}' : (d.status == 'online' ? 'en línea' : '—')}'),
                ],
              ),
            ),
          ),
          _row('Estado', d.status == 'online' ? 'En línea' : 'Sin conexión'),
          _row('Velocidad', p == null ? '—' : '${p.kmh.round()} km/h'),
          _row('Batería', p?.attr['battery'] != null ? '${p!.attr['battery']} V' : '—'),
          _row('En movimiento', p == null ? '—' : (p.motion ? 'Sí' : 'No')),
          _row('Última señal', p?.serverTime ?? '—'),
          _row('Coordenadas',
              (p != null && p.valid) ? '${p.lat.toStringAsFixed(5)}, ${p.lon.toStringAsFixed(5)}' : 'esperando GPS'),
          const SizedBox(height: 12),
          // Frecuencia del recorrido
          const Text('Frecuencia del recorrido',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: freqCmd.keys
                .map((k) => ChoiceChip(
                      label: Text(k),
                      selected: _freq == k,
                      onSelected: (_) => setState(() => _freq = k),
                    ))
                .toList(),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('Se enviaría: ${freqCmd[_freq]}',
                style: const TextStyle(color: Color(0xFF2BA84A))),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => HistoryScreen(api: widget.api, device: d))),
            icon: const Icon(Icons.route),
            label: const Text('Historial de recorrido'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => InstallScreen(device: d))),
            icon: const Icon(Icons.build_outlined),
            label: const Text('Instalación (ficha del coche)'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => TechSheetScreen(api: widget.api, device: d))),
            icon: const Icon(Icons.info_outline),
            label: const Text('Ficha técnica y estado'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => ShareScreen(devices: [d]))),
            icon: const Icon(Icons.link),
            label: const Text('Compartir (enlace temporal)'),
          ),
          if (_err != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text('Error: $_err', style: const TextStyle(color: Colors.red)),
            ),
        ],
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 2, child: Text(k, style: const TextStyle(color: Colors.grey))),
            Expanded(
                flex: 3,
                child: Text(v,
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
          ],
        ),
      );
}
