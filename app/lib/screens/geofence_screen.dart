import 'package:flutter/material.dart';
import '../traccar.dart';
import '../models.dart';

/// Geocercas circulares: se crean en el servidor y se vinculan al equipo.
class GeofenceScreen extends StatefulWidget {
  final Traccar api;
  final Device device;
  final Pos? position;
  const GeofenceScreen({super.key, required this.api, required this.device, this.position});
  @override
  State<GeofenceScreen> createState() => _GeofenceScreenState();
}

class _GeofenceScreenState extends State<GeofenceScreen> {
  final _name = TextEditingController(text: 'Zona');
  final _radius = TextEditingController(text: '300');
  final _lat = TextEditingController();
  final _lon = TextEditingController();
  List<Map<String, dynamic>> _list = [];
  bool _busy = false;
  String? _msg;

  @override
  void initState() {
    super.initState();
    final p = widget.position;
    if (p != null && p.valid) {
      _lat.text = p.lat.toStringAsFixed(6);
      _lon.text = p.lon.toStringAsFixed(6);
    }
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _radius.dispose();
    _lat.dispose();
    _lon.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final l = await widget.api.geofences();
      if (mounted) setState(() => _list = l);
    } catch (e) {
      if (mounted) setState(() => _msg = '$e');
    }
  }

  Future<void> _create() async {
    final lat = double.tryParse(_lat.text.replaceAll(',', '.'));
    final lon = double.tryParse(_lon.text.replaceAll(',', '.'));
    final r = double.tryParse(_radius.text.replaceAll(',', '.'));
    if (lat == null || lon == null || r == null || r <= 0) {
      setState(() => _msg = 'Revisa latitud, longitud y radio.');
      return;
    }
    setState(() {
      _busy = true;
      _msg = null;
    });
    try {
      await widget.api.createCircleGeofence(
          widget.device.id, _name.text.trim().isEmpty ? 'Zona' : _name.text.trim(), lat, lon, r);
      _msg = 'Geocerca creada y vinculada al equipo ✓';
      await _load();
    } catch (e) {
      _msg = 'No se pudo crear: $e';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Geocercas')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Nueva zona circular',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TextField(
              controller: _name,
              decoration: const InputDecoration(
                  labelText: 'Nombre', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
                child: TextField(
                    controller: _lat,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                    decoration: const InputDecoration(
                        labelText: 'Latitud', border: OutlineInputBorder()))),
            const SizedBox(width: 8),
            Expanded(
                child: TextField(
                    controller: _lon,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                    decoration: const InputDecoration(
                        labelText: 'Longitud', border: OutlineInputBorder()))),
          ]),
          const SizedBox(height: 8),
          TextField(
              controller: _radius,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  labelText: 'Radio (metros)', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _busy ? null : _create,
            child: const Text('Crear geocerca'),
          ),
          if (_msg != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_msg!, textAlign: TextAlign.center),
            ),
          const SizedBox(height: 16),
          const Text('Geocercas del servidor',
              style: TextStyle(fontWeight: FontWeight.bold)),
          if (_list.isEmpty)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text('Todavía no hay geocercas.'),
            ),
          ..._list.map((g) => ListTile(
                dense: true,
                leading: const Icon(Icons.radio_button_checked, size: 18),
                title: Text((g['name'] ?? '') as String),
                subtitle: Text((g['area'] ?? '') as String,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              )),
        ],
      ),
    );
  }
}
