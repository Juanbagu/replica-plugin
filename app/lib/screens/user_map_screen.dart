import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models.dart';
import '../boot.dart';

/// Vista en vivo para usuarios (no superadmin). Los datos llegan por la función
/// de servidor "traccar-live": el token de Traccar nunca sale al móvil, y el
/// servidor filtra a las balizas asignadas al usuario (si tiene asignaciones).
class UserMapScreen extends StatefulWidget {
  const UserMapScreen({super.key});
  @override
  State<UserMapScreen> createState() => _UserMapScreenState();
}

class _UserMapScreenState extends State<UserMapScreen> {
  GoogleMapController? _controller;
  List<Device> _devices = [];
  Map<int, Pos> _pos = {};
  String? _err;
  bool _firstLoad = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _askLocation();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _askLocation() async {
    try {
      final st = await Permission.locationWhenInUse.status;
      if (!st.isGranted) await Permission.locationWhenInUse.request();
    } catch (_) {}
  }

  Future<dynamic> _invoke(String action) async {
    final res = await Supabase.instance.client.functions
        .invoke('traccar-live', body: {'action': action});
    if (res.status != 200) {
      final d = res.data;
      final msg = (d is Map && d['error'] != null)
          ? d['error'].toString()
          : 'Error ${res.status}';
      throw Exception(msg);
    }
    return res.data;
  }

  Future<void> _load() async {
    try {
      final d = await _invoke('devices') as List;
      final p = await _invoke('positions') as List;
      final m = <int, Pos>{};
      for (final e in p) {
        final ps = Pos.fromJson(e as Map<String, dynamic>);
        m[ps.deviceId] = ps;
      }
      if (!mounted) return;
      setState(() {
        _devices = d.map((e) => Device.fromJson(e as Map<String, dynamic>)).toList();
        _pos = m;
        _err = null;
        _firstLoad = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _err = '$e';
          _firstLoad = false;
        });
      }
    }
  }

  Set<Marker> _markers() {
    final set = <Marker>{};
    for (final d in _devices) {
      final p = _pos[d.id];
      if (p != null && p.hasFix) {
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

  Future<void> _logout() async {
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {}
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context,
        MaterialPageRoute(builder: (_) => const RootGate()), (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis balizas'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
          IconButton(onPressed: _logout, icon: const Icon(Icons.logout)),
        ],
      ),
      body: Column(
        children: [
          if (_err != null)
            Container(
              width: double.infinity,
              color: Colors.red.shade100,
              padding: const EdgeInsets.all(8),
              child: Text(_err!, style: const TextStyle(fontSize: 12)),
            ),
          Expanded(
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: const CameraPosition(
                      target: LatLng(40.4, -3.7), zoom: 5),
                  markers: _markers(),
                  myLocationEnabled: true,
                  myLocationButtonEnabled: true,
                  onMapCreated: (c) => _controller = c,
                ),
                if (_firstLoad)
                  const Center(child: CircularProgressIndicator()),
                if (!_firstLoad && _devices.isEmpty && _err == null)
                  const Center(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('Aún no tienes balizas asignadas.'),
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
