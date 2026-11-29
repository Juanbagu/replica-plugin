import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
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
  GoogleMapController? _controller;

  @override
  void initState() {
    super.initState();
    _askLocation();
  }

  /// Pide el permiso de ubicación para el punto azul "Tú". Si se niega, la app sigue igual.
  Future<void> _askLocation() async {
    try {
      final st = await Permission.locationWhenInUse.status;
      if (!st.isGranted) await Permission.locationWhenInUse.request();
    } catch (_) {}
  }

  Set<Marker> _markers() {
    final set = <Marker>{};
    for (final d in widget.devices) {
      if (!widget.visible.contains(d.id)) continue;
      final p = widget.pos[d.id];
      if (p != null && p.valid && p.lat != 0) {
        set.add(Marker(
          markerId: MarkerId('d${d.id}'),
          position: LatLng(p.lat, p.lon),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          infoWindow: InfoWindow(
            title: d.name.isEmpty ? d.uniqueId : d.name,
            snippet: '${p.kmh.round()} km/h · ${d.status == 'online' ? 'en línea' : 'sin conexión'}',
          ),
        ));
      }
    }
    return set;
  }

  Future<void> _fit() async {
    for (final d in widget.devices) {
      if (!widget.visible.contains(d.id)) continue;
      final p = widget.pos[d.id];
      if (p != null && p.valid && p.lat != 0) {
        await _controller?.animateCamera(
            CameraUpdate.newLatLngZoom(LatLng(p.lat, p.lon), 15));
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final markers = _markers();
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
          Expanded(
            child: GoogleMap(
              initialCameraPosition: const CameraPosition(
                target: LatLng(40.4, -3.7),
                zoom: 5,
              ),
              markers: markers,
              myLocationEnabled: true,
              myLocationButtonEnabled: true,
              zoomControlsEnabled: true,
              onMapCreated: (c) => _controller = c,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _fit,
        tooltip: 'Centrar en la baliza',
        child: const Icon(Icons.center_focus_strong),
      ),
    );
  }
}
