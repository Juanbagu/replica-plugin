import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models.dart';

class MapTab extends StatefulWidget {
  final List<Device> devices;
  final Map<int, Pos> pos;
  final Set<int> visible;
  final String? err;
  const MapTab({
    super.key,
    required this.devices,
    required this.pos,
    required this.visible,
    this.err,
  });
  @override
  State<MapTab> createState() => _MapTabState();
}

class _MapTabState extends State<MapTab> {
  final _map = MapController();

  void _fit() {
    for (final d in widget.devices) {
      if (!widget.visible.contains(d.id)) continue;
      final p = widget.pos[d.id];
      if (p != null && p.valid && p.lat != 0) {
        _map.move(LatLng(p.lat, p.lon), 14);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>[];
    for (final d in widget.devices) {
      if (!widget.visible.contains(d.id)) continue;
      final p = widget.pos[d.id];
      if (p != null && p.valid && p.lat != 0) {
        markers.add(Marker(
          point: LatLng(p.lat, p.lon),
          width: 150,
          height: 54,
          child: _pin(d, p),
        ));
      }
    }
    return Scaffold(
      body: Column(
        children: [
          if (widget.err != null)
            Container(
              width: double.infinity,
              color: Colors.red.shade100,
              padding: const EdgeInsets.all(8),
              child: Text('Sin conexión al servidor: ${widget.err}',
                  style: const TextStyle(fontSize: 12)),
            ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Row(
              children: [
                const Icon(Icons.map, size: 16),
                const SizedBox(width: 6),
                const Text('Google Maps',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                const Spacer(),
                Text('${markers.length} en el mapa',
                    style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
          Expanded(
            child: FlutterMap(
              mapController: _map,
              options: MapOptions(
                initialCenter: LatLng(40.4, -3.7),
                initialZoom: 6,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'app.geofleet',
                ),
                MarkerLayer(markers: markers),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _fit,
        tooltip: 'Centrar',
        child: const Icon(Icons.center_focus_strong),
      ),
    );
  }

  Widget _pin(Device d, Pos p) {
    final label = '${d.name.isEmpty ? d.uniqueId : d.name} · ${p.kmh.round()} km/h';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.black26),
          ),
          child: Text(label,
              style: const TextStyle(fontSize: 10, color: Colors.black),
              overflow: TextOverflow.ellipsis),
        ),
        const Icon(Icons.location_on, color: Color(0xFF2BA84A), size: 30),
      ],
    );
  }
}
