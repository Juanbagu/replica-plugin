import 'dart:async';
import 'package:flutter/material.dart';
import '../traccar.dart';
import '../models.dart';
import 'history_screen.dart';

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
    return Scaffold(
      appBar: AppBar(title: Text(d.name.isEmpty ? d.uniqueId : d.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _row('Estado', d.status == 'online' ? 'En línea' : 'Sin conexión'),
          _row('IMEI', d.uniqueId),
          if (p != null) ...[
            _row('Velocidad', '${p.kmh.round()} km/h'),
            _row(
                'Cobertura GPS',
                p.valid
                    ? '${p.sats ?? '?'} satélites'
                    : 'sin señal GPS (última posición conocida)'),
            _row('Batería', p.attr['battery'] != null
                ? '${p.attr['battery']} V'
                : '—'),
            _row('Señal GSM (rssi)', '${p.attr['rssi'] ?? '—'}'),
            _row('En movimiento', p.motion ? 'Sí' : 'No'),
            _row('Última señal (servidor)', p.serverTime ?? '—'),
            _row(
                'Coordenadas',
                p.valid
                    ? '${p.lat.toStringAsFixed(5)}, ${p.lon.toStringAsFixed(5)}'
                    : 'esperando señal GPS'),
          ] else
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text('Cargando posición…'),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: FilledButton.icon(
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => HistoryScreen(
                          api: widget.api, device: widget.device))),
              icon: const Icon(Icons.route),
              label: const Text('Historial de recorrido'),
            ),
          ),
          if (_err != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child:
                  Text('Error: $_err', style: const TextStyle(color: Colors.red)),
            ),
        ],
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                flex: 2,
                child: Text(k, style: const TextStyle(color: Colors.grey))),
            Expanded(
              flex: 3,
              child: Text(v,
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}
