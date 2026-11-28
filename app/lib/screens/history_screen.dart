import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../traccar.dart';
import '../models.dart';

class HistoryScreen extends StatefulWidget {
  final Traccar api;
  final Device device;
  const HistoryScreen({super.key, required this.api, required this.device});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<LatLng> _pts = [];
  String _label = 'Hoy';
  double _km = 0;
  bool _loading = true;
  String? _err;

  @override
  void initState() {
    super.initState();
    _load(0);
  }

  Future<void> _load(int daysAgo) async {
    setState(() {
      _loading = true;
      _err = null;
      _label = daysAgo == 0 ? 'Hoy' : 'Ayer';
    });
    try {
      final now = DateTime.now();
      final start =
          DateTime(now.year, now.month, now.day).subtract(Duration(days: daysAgo));
      final end = daysAgo == 0 ? now : start.add(const Duration(days: 1));
      final pts = await widget.api.routeFor(
        widget.device.id,
        start.toUtc().toIso8601String(),
        end.toUtc().toIso8601String(),
      );
      final list = <LatLng>[];
      double km = 0;
      LatLng? prev;
      const dist = Distance();
      for (final p in pts) {
        if (p.valid && p.lat != 0) {
          final c = LatLng(p.lat, p.lon);
          if (prev != null) km += dist(prev, c) / 1000;
          list.add(c);
          prev = c;
        }
      }
      if (!mounted) return;
      setState(() {
        _pts = list;
        _km = km;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _err = '$e';
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final center = _pts.isNotEmpty ? _pts.first : LatLng(40.4, -3.7);
    final d = widget.device;
    return Scaffold(
      appBar: AppBar(
          title: Text('Recorrido · ${d.name.isEmpty ? d.uniqueId : d.name}')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                ChoiceChip(
                    label: const Text('Hoy'),
                    selected: _label == 'Hoy',
                    onSelected: (_) => _load(0)),
                const SizedBox(width: 8),
                ChoiceChip(
                    label: const Text('Ayer'),
                    selected: _label == 'Ayer',
                    onSelected: (_) => _load(1)),
                const Spacer(),
                Text('${_km.toStringAsFixed(1)} km · ${_pts.length} pts'),
              ],
            ),
          ),
          if (_err != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child:
                  Text('Error: $_err', style: const TextStyle(color: Colors.red)),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : FlutterMap(
                    options: MapOptions(
                      initialCenter: center,
                      initialZoom: _pts.isEmpty ? 6 : 14,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'app.geofleet',
                      ),
                      if (_pts.length >= 2)
                        PolylineLayer(polylines: [
                          Polyline(
                              points: _pts,
                              strokeWidth: 4,
                              color: const Color(0xFF2BA84A)),
                        ]),
                      MarkerLayer(markers: [
                        if (_pts.isNotEmpty)
                          Marker(
                              point: _pts.first,
                              width: 22,
                              height: 22,
                              child: const _Dot(Colors.green)),
                        if (_pts.isNotEmpty)
                          Marker(
                              point: _pts.last,
                              width: 22,
                              height: 22,
                              child: const _Dot(Colors.red)),
                      ]),
                    ],
                  ),
          ),
          if (!_loading && _pts.isEmpty && _err == null)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                  'Sin recorrido en ese periodo (no hubo posiciones GPS válidas).'),
            ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  const _Dot(this.color);
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
        ),
      );
}
