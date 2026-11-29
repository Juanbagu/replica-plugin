import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
  BitmapDescriptor? _carIcon;

  // Estela (track) por dispositivo, acumulada mientras se mueve.
  final Map<int, List<LatLng>> _trails = {};
  static const _maxTrail = 1000;

  @override
  void initState() {
    super.initState();
    _askLocation();
    _buildCarIcon();
    _appendTrails();
  }

  @override
  void didUpdateWidget(covariant MapTab old) {
    super.didUpdateWidget(old);
    _appendTrails();
  }

  /// Añade la posición actual de cada equipo visible a su estela si se ha movido.
  void _appendTrails() {
    for (final d in widget.devices) {
      final p = widget.pos[d.id];
      if (p == null || !p.hasFix) continue;
      final point = LatLng(p.lat, p.lon);
      final list = _trails.putIfAbsent(d.id, () => <LatLng>[]);
      if (list.isEmpty || _dist(list.last, point) > 3) {
        list.add(point);
        if (list.length > _maxTrail) list.removeAt(0);
      }
    }
  }

  // Distancia aproximada en metros (suficiente para filtrar puntos repetidos).
  double _dist(LatLng a, LatLng b) {
    const r = 6371000.0;
    final dLat = (b.latitude - a.latitude) * math.pi / 180;
    final dLon = (b.longitude - a.longitude) * math.pi / 180;
    final la1 = a.latitude * math.pi / 180;
    final la2 = b.latitude * math.pi / 180;
    final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(la1) * math.cos(la2) * math.sin(dLon / 2) * math.sin(dLon / 2);
    return r * 2 * math.atan2(math.sqrt(h), math.sqrt(1 - h));
  }

  double _bearing(LatLng a, LatLng b) {
    final dLon = (b.longitude - a.longitude) * math.pi / 180;
    final la1 = a.latitude * math.pi / 180;
    final la2 = b.latitude * math.pi / 180;
    final y = math.sin(dLon) * math.cos(la2);
    final x = math.cos(la1) * math.sin(la2) -
        math.sin(la1) * math.cos(la2) * math.cos(dLon);
    final deg = math.atan2(y, x) * 180 / math.pi;
    return (deg + 360) % 360;
  }

  /// Dibuja un cochecito (vista cenital) apuntando al norte; el giro lo da la
  /// rotación del marcador según el rumbo.
  Future<void> _buildCarIcon() async {
    const s = 72.0;
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    final body = Paint()..color = const Color(0xFF2BA84A);
    final glass = Paint()..color = const Color(0xFFCDEBD9);
    final outline = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final rr = RRect.fromRectAndRadius(
        const Rect.fromLTWH(20, 8, 32, 56), const Radius.circular(11));
    canvas.drawRRect(rr, body);
    canvas.drawRRect(rr, outline);
    // lunas delantera (arriba) y trasera
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(24, 15, 24, 11), const Radius.circular(4)),
        glass);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(24, 40, 24, 11), const Radius.circular(4)),
        glass);
    // morro (punta que indica el sentido de la marcha)
    final nose = Paint()..color = const Color(0xFF12663C);
    final path = Path()
      ..moveTo(36, 1)
      ..lineTo(29, 11)
      ..lineTo(43, 11)
      ..close();
    canvas.drawPath(path, nose);
    final img = await rec.endRecording().toImage(s.toInt(), s.toInt());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    if (!mounted || data == null) return;
    setState(() => _carIcon = BitmapDescriptor.fromBytes(data.buffer.asUint8List()));
  }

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
      if (p == null || !p.hasFix) continue;
      // rumbo: el que reporta el equipo o, si no, calculado de la estela
      double rot = p.course;
      final trail = _trails[d.id];
      if (rot == 0 && trail != null && trail.length >= 2) {
        rot = _bearing(trail[trail.length - 2], trail.last);
      }
      set.add(Marker(
        markerId: MarkerId('d${d.id}'),
        position: LatLng(p.lat, p.lon),
        icon: _carIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        rotation: rot,
        flat: _carIcon != null,
        anchor: const Offset(0.5, 0.5),
        infoWindow: InfoWindow(
          title: d.name.isEmpty ? d.uniqueId : d.name,
          snippet:
              '${p.kmh.round()} km/h · ${d.status == 'online' ? 'en línea' : 'sin conexión'}',
        ),
      ));
    }
    return set;
  }

  Set<Polyline> _polylines() {
    final set = <Polyline>{};
    for (final d in widget.devices) {
      if (!widget.visible.contains(d.id)) continue;
      final trail = _trails[d.id];
      if (trail != null && trail.length >= 2) {
        set.add(Polyline(
          polylineId: PolylineId('t${d.id}'),
          points: List<LatLng>.from(trail),
          width: 5,
          color: const Color(0xFF2BA84A),
        ));
      }
    }
    return set;
  }

  Future<void> _fit() async {
    for (final d in widget.devices) {
      if (!widget.visible.contains(d.id)) continue;
      final p = widget.pos[d.id];
      if (p != null && p.hasFix) {
        await _controller?.animateCamera(
            CameraUpdate.newLatLngZoom(LatLng(p.lat, p.lon), 16));
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
              markers: _markers(),
              polylines: _polylines(),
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
