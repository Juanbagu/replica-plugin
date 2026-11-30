import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models.dart';

/// Mapa en vivo reutilizable: cochecito dinámico orientado al rumbo y estela del
/// track. El coche se dibuja a tamaño real (según la densidad de pantalla) y
/// cambia de tamaño con el zoom: grande al alejar, pequeño al acercar.
class LiveMapView extends StatefulWidget {
  final List<Device> devices;
  final Map<int, Pos> pos;
  final Set<int> visible;
  final String? err;
  const LiveMapView({
    super.key,
    required this.devices,
    required this.pos,
    required this.visible,
    this.err,
  });
  @override
  State<LiveMapView> createState() => _LiveMapViewState();
}

class _LiveMapViewState extends State<LiveMapView> {
  GoogleMapController? _controller;
  final Map<int, List<LatLng>> _trails = {};
  static const _maxTrail = 1000;

  double _dpr = 2.5;
  double _zoom = 5;
  final Map<int, BitmapDescriptor> _carCache = {}; // tamaño lógico -> icono
  BitmapDescriptor? _car;
  int? _building;

  // Globito al tocar el coche: baliza seleccionada y su posición en pantalla.
  int? _selected;
  Offset? _popup;

  @override
  void initState() {
    super.initState();
    _askLocation();
    _appendTrails();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _dpr = MediaQuery.of(context).devicePixelRatio;
    _ensureCar();
  }

  @override
  void didUpdateWidget(covariant LiveMapView old) {
    super.didUpdateWidget(old);
    _appendTrails();
  }

  // Tamaño lógico del coche según el zoom (grande al alejar, pequeño al acercar),
  // redondeado a múltiplos de 6 para no regenerar el icono a cada micro-movimiento.
  int _sizeForZoom(double z) {
    final s = (74 - (z - 6) * 4).clamp(30.0, 74.0);
    return (s / 6).round() * 6;
  }

  Future<void> _ensureCar() async {
    final size = _sizeForZoom(_zoom);
    if (_carCache.containsKey(size)) {
      if (_car != _carCache[size] && mounted) {
        setState(() => _car = _carCache[size]);
      }
      return;
    }
    if (_building == size) return;
    _building = size;
    final icon = await _buildCar(size * _dpr);
    _carCache[size] = icon;
    _building = null;
    if (!mounted) return;
    if (_sizeForZoom(_zoom) == size) setState(() => _car = icon);
  }

  void _onCamera(CameraPosition c) {
    _zoom = c.zoom;
    final size = _sizeForZoom(_zoom);
    if (!_carCache.containsKey(size) || _car != _carCache[size]) _ensureCar();
    if (_selected != null) setState(() => _selected = null); // oculta el globito al mover
  }

  /// Muestra el globito con los datos de la baliza (incluida la batería) al tocarla.
  Future<void> _showPopup(int id) async {
    final p = widget.pos[id];
    if (p == null || _controller == null) return;
    try {
      final sc = await _controller!.getScreenCoordinate(LatLng(p.lat, p.lon));
      if (!mounted) return;
      setState(() {
        _selected = id;
        _popup = Offset(sc.x / _dpr, sc.y / _dpr);
      });
    } catch (_) {}
  }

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

  /// Dibuja un coche (vista cenital) apuntando al norte, de lado [px] píxeles.
  Future<BitmapDescriptor> _buildCar(double px) async {
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    final s = px;
    final body = Paint()..color = const Color(0xFF1E9E54);
    final glass = Paint()..color = const Color(0xFFD7F0E2);
    final outline = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.05;
    // carrocería
    final rr = RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.27, s * 0.17, s * 0.46, s * 0.74),
        Radius.circular(s * 0.15));
    canvas.drawRRect(rr, body);
    canvas.drawRRect(rr, outline);
    // lunas
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(s * 0.31, s * 0.24, s * 0.38, s * 0.15),
            Radius.circular(s * 0.05)),
        glass);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(s * 0.31, s * 0.62, s * 0.38, s * 0.15),
            Radius.circular(s * 0.05)),
        glass);
    // morro: triángulo marcado que señala el sentido de la marcha
    final nose = Paint()..color = const Color(0xFF0E5E33);
    final path = Path()
      ..moveTo(s * 0.5, s * 0.01)
      ..lineTo(s * 0.30, s * 0.19)
      ..lineTo(s * 0.70, s * 0.19)
      ..close();
    canvas.drawPath(path, nose);
    final img =
        await rec.endRecording().toImage(px.round(), px.round());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(data!.buffer.asUint8List());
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
      double rot = p.course;
      final trail = _trails[d.id];
      if (rot == 0 && trail != null && trail.length >= 2) {
        rot = _bearing(trail[trail.length - 2], trail.last);
      }
      set.add(Marker(
        markerId: MarkerId('d${d.id}'),
        position: LatLng(p.lat, p.lon),
        icon: _car ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        rotation: rot,
        flat: _car != null,
        anchor: const Offset(0.5, 0.5),
        onTap: () => _showPopup(d.id),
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
          color: const Color(0xFF1E9E54),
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

  /// Tarjeta (globito) con nombre, velocidad y batería; batería en rojo si <20%.
  Widget? _popupCard() {
    if (_selected == null || _popup == null) return null;
    final match = widget.devices.where((e) => e.id == _selected).toList();
    if (match.isEmpty) return null;
    final dev = match.first;
    final p = widget.pos[_selected];
    final pct = p?.batteryPct;
    final low = pct != null && pct < 20;
    const w = 190.0;
    final maxLeft = MediaQuery.of(context).size.width - w - 4;
    return Positioned(
      left: (_popup!.dx - w / 2).clamp(4.0, maxLeft < 4 ? 4.0 : maxLeft),
      top: (_popup!.dy - 104).clamp(4.0, double.infinity),
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: w,
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(dev.name.isEmpty ? dev.uniqueId : dev.name,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(
                  '${p?.kmh.round() ?? 0} km/h · ${dev.status == 'online' ? 'en línea' : 'sin conexión'}',
                  style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 2),
              Row(children: [
                Icon(low ? Icons.battery_alert : Icons.battery_full,
                    size: 16, color: low ? Colors.red : Colors.green),
                const SizedBox(width: 4),
                Text(
                  pct != null ? 'Batería: $pct%' : 'Batería: —',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: low ? FontWeight.bold : FontWeight.normal,
                      color: low ? Colors.red : null),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final popup = _popupCard();
    return Stack(
      children: [
        GoogleMap(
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
          onCameraMove: _onCamera,
          onTap: (_) {
            if (_selected != null) setState(() => _selected = null);
          },
        ),
        if (popup != null) popup,
        if (widget.err != null)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              color: Colors.red.shade100,
              padding: const EdgeInsets.all(8),
              child: Text('Sin conexión al servidor: ${widget.err}',
                  style: const TextStyle(fontSize: 12)),
            ),
          ),
        Positioned(
          right: 12,
          bottom: 12,
          child: FloatingActionButton(
            heroTag: 'fitCar',
            onPressed: _fit,
            tooltip: 'Centrar en la baliza',
            child: const Icon(Icons.center_focus_strong),
          ),
        ),
      ],
    );
  }
}
