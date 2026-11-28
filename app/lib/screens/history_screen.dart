import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../traccar.dart';
import '../models.dart';

double _haversineKm(LatLng a, LatLng b) {
  const r = 6371.0;
  final dLat = (b.latitude - a.latitude) * math.pi / 180;
  final dLon = (b.longitude - a.longitude) * math.pi / 180;
  final la1 = a.latitude * math.pi / 180;
  final la2 = b.latitude * math.pi / 180;
  final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(la1) * math.cos(la2) * math.sin(dLon / 2) * math.sin(dLon / 2);
  return r * 2 * math.atan2(math.sqrt(h), math.sqrt(1 - h));
}

class HistoryScreen extends StatefulWidget {
  final Traccar api;
  final Device device;
  const HistoryScreen({super.key, required this.api, required this.device});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  GoogleMapController? _controller;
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
      final start = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: daysAgo));
      final end = daysAgo == 0 ? now : start.add(const Duration(days: 1));
      final pts = await widget.api.routeFor(
        widget.device.id,
        start.toUtc().toIso8601String(),
        end.toUtc().toIso8601String(),
      );
      final list = <LatLng>[];
      double km = 0;
      LatLng? prev;
      for (final p in pts) {
        if (p.valid && p.lat != 0) {
          final c = LatLng(p.lat, p.lon);
          if (prev != null) km += _haversineKm(prev, c);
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
      if (list.isNotEmpty) {
        await _controller?.animateCamera(
            CameraUpdate.newLatLngZoom(list.first, 14));
      }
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
    final d = widget.device;
    final markers = <Marker>{};
    final polylines = <Polyline>{};
    if (_pts.isNotEmpty) {
      markers.add(Marker(
          markerId: const MarkerId('ini'),
          position: _pts.first,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          infoWindow: const InfoWindow(title: 'Inicio')));
      markers.add(Marker(
          markerId: const MarkerId('fin'),
          position: _pts.last,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: const InfoWindow(title: 'Fin')));
    }
    if (_pts.length >= 2) {
      polylines.add(Polyline(
        polylineId: const PolylineId('ruta'),
        points: _pts,
        width: 5,
        color: const Color(0xFF2BA84A),
      ));
    }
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
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: const CameraPosition(
                      target: LatLng(40.4, -3.7), zoom: 5),
                  markers: markers,
                  polylines: polylines,
                  onMapCreated: (c) => _controller = c,
                ),
                if (_loading)
                  const Center(child: CircularProgressIndicator()),
                if (!_loading && _pts.isEmpty && _err == null)
                  const Center(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('Sin recorrido en ese periodo.'),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
