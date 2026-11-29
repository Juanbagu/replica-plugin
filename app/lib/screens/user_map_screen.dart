import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models.dart';
import '../boot.dart';
import '../notifier.dart';
import '../widgets/live_map.dart';

/// Vista en vivo para usuarios (no superadmin). Los datos llegan por la función
/// de servidor "traccar-live": el token de Traccar nunca sale al móvil, y el
/// servidor filtra a las balizas asignadas al usuario. Mismo mapa (coche + estela).
class UserMapScreen extends StatefulWidget {
  const UserMapScreen({super.key});
  @override
  State<UserMapScreen> createState() => _UserMapScreenState();
}

class _UserMapScreenState extends State<UserMapScreen> {
  List<Device> _devices = [];
  Map<int, Pos> _pos = {};
  String? _err;
  bool _firstLoad = true;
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

  Future<dynamic> _invoke(String action) async {
    final res = await Supabase.instance.client.functions
        .invoke('traccar-live', body: {'action': action});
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
        _devices =
            d.map((e) => Device.fromJson(e as Map<String, dynamic>)).toList();
        _pos = m;
        _err = null;
        _firstLoad = false;
      });
      Notifier.process(_devices, m); // avisa de arranques/paradas/cobertura
    } catch (e) {
      if (mounted) {
        setState(() {
          _err = '$e';
          _firstLoad = false;
        });
      }
    }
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
      body: _firstLoad
          ? const Center(child: CircularProgressIndicator())
          : (_devices.isEmpty && _err == null)
              ? const Center(child: Text('Aún no tienes balizas asignadas.'))
              : LiveMapView(
                  devices: _devices,
                  pos: _pos,
                  visible: _devices.map((d) => d.id).toSet(),
                  err: _err,
                ),
    );
  }
}
