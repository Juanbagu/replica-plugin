import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../traccar.dart';
import '../models.dart';
import 'login_screen.dart';
import 'device_screen.dart';

class HomeScreen extends StatefulWidget {
  final Traccar api;
  const HomeScreen({super.key, required this.api});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _map = MapController();
  List<Device> _devices = [];
  Map<int, Pos> _pos = {};
  LatLng? _me; // mi ubicación
  Timer? _timer;
  String? _err;
  bool _firstFit = true;

  @override
  void initState() {
    super.initState();
    _refresh();
    _locate();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final devs = await widget.api.devices();
      final pos = await widget.api.positionsFor(devs.map((d) => d.id).toList());
      if (!mounted) return;
      setState(() {
        _devices = devs;
        _pos = pos;
        _err = null;
      });
      if (_firstFit) {
        _firstFit = false;
        _fit();
      }
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    }
  }

  /// Pide permiso y obtiene la ubicación del teléfono (opcional, sin romper si falla).
  Future<void> _locate({bool center = false}) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return;
      }
      final p = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() => _me = LatLng(p.latitude, p.longitude));
      if (center && _me != null) _map.move(_me!, 15);
    } catch (_) {/* sin ubicación, no pasa nada */}
  }

  void _fit() {
    for (final p in _pos.values) {
      if (p.valid && p.lat != 0) {
        _map.move(LatLng(p.lat, p.lon), 14);
        return;
      }
    }
    if (_me != null) _map.move(_me!, 13);
  }

  Future<void> _logout() async {
    try {
      await const FlutterSecureStorage().deleteAll();
    } catch (_) {}
    if (!mounted) return;
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>[];
    for (final d in _devices) {
      final p = _pos[d.id];
      if (p != null && p.valid && p.lat != 0) {
        markers.add(Marker(
          point: LatLng(p.lat, p.lon),
          width: 140,
          height: 54,
          child: _pin(d, p),
        ));
      }
    }
    if (_me != null) {
      markers.add(Marker(
        point: _me!,
        width: 26,
        height: 26,
        child: _meDot(),
      ));
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mapa'),
        actions: [
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh)),
          IconButton(onPressed: _logout, icon: const Icon(Icons.logout)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _locate(center: true),
        tooltip: 'Mi ubicación',
        child: const Icon(Icons.my_location),
      ),
      body: Column(
        children: [
          if (_err != null)
            Container(
              width: double.infinity,
              color: Colors.red.shade100,
              padding: const EdgeInsets.all(8),
              child: Text('Sin conexión al servidor: $_err',
                  style: const TextStyle(fontSize: 12)),
            ),
          Expanded(
            flex: 3,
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
          Expanded(
            flex: 2,
            child: ListView(
              children: _devices.map((d) {
                final p = _pos[d.id];
                final online = d.status == 'online';
                return ListTile(
                  leading: Icon(Icons.gps_fixed,
                      color: online ? Colors.green : Colors.grey),
                  title: Text(d.name.isEmpty ? d.uniqueId : d.name),
                  subtitle: Text(_sub(d, p)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              DeviceScreen(api: widget.api, device: d))),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _meDot() => Container(
        decoration: BoxDecoration(
          color: const Color(0xFF2B7FFF),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 3)],
        ),
      );

  Widget _pin(Device d, Pos p) {
    final label =
        '${d.name.isEmpty ? d.uniqueId : d.name} · ${p.kmh.round()} km/h';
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
        const Icon(Icons.location_on, color: Color(0xFF2BA84A), size: 28),
      ],
    );
  }

  String _sub(Device d, Pos? p) {
    if (p == null) return d.status;
    final parts = <String>['${p.kmh.round()} km/h'];
    if (p.sats != null) parts.add('GPS ${p.sats} sat');
    if (!p.valid) parts.add('sin señal GPS');
    parts.add(d.status == 'online' ? 'en línea' : 'sin conexión');
    return parts.join(' · ');
  }
}
