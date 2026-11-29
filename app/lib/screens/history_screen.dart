import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../traccar.dart';
import '../models.dart';
import '../route_math.dart';
import '../time_es.dart';

/// Máximo de días por consulta: evita descargar y dibujar meses enteros.
const _maxDays = 31;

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
  List<Stop> _stops = [];
  double _km = 0;
  bool _loading = false;
  String? _err;

  // Rango elegido en hora de España (hora de pared)
  late DateTime _from;
  late DateTime _to;

  @override
  void initState() {
    super.initState();
    final now = toMadrid(DateTime.now().toUtc()); // "hoy" en hora de España, no la del móvil
    _from = DateTime(now.year, now.month, now.day, 0, 0);
    _to = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    _load();
  }

  Future<void> _load() async {
    if (_to.difference(_from).inDays > _maxDays) {
      setState(() => _err = 'El rango máximo es de $_maxDays días.');
      return;
    }
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final pts = await widget.api.routeFor(
        widget.device.id,
        fromMadrid(_from).toIso8601String(),
        fromMadrid(_to).toIso8601String(),
      );
      final valid = pts.where((p) => p.hasFix).toList();
      var km = 0.0;
      for (var i = 1; i < valid.length; i++) {
        km += haversineKm(
            LatLng(valid[i - 1].lat, valid[i - 1].lon), LatLng(valid[i].lat, valid[i].lon));
      }
      final list = thin(valid).map((p) => LatLng(p.lat, p.lon)).toList();
      if (!mounted) return;
      setState(() {
        _pts = list;
        _km = km;
        _stops = detectStops(valid);
        _loading = false;
      });
      if (list.isNotEmpty) {
        await _controller?.animateCamera(CameraUpdate.newLatLngZoom(list.first, 14));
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

  Future<void> _pickDate(bool from) async {
    final base = from ? _from : _to;
    final d = await showDatePicker(
        context: context,
        initialDate: base,
        firstDate: DateTime(2020),
        lastDate: DateTime.now().add(const Duration(days: 1)));
    if (d == null) return;
    setState(() {
      if (from) {
        _from = DateTime(d.year, d.month, d.day, _from.hour, _from.minute);
      } else {
        _to = DateTime(d.year, d.month, d.day, _to.hour, _to.minute);
      }
    });
  }

  Future<void> _pickTime(bool from) async {
    final base = from ? _from : _to;
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay(hour: base.hour, minute: base.minute));
    if (t == null) return;
    setState(() {
      if (from) {
        _from = DateTime(_from.year, _from.month, _from.day, t.hour, t.minute);
      } else {
        _to = DateTime(_to.year, _to.month, _to.day, t.hour, t.minute);
      }
    });
  }

  Future<void> _openMaps(LatLng at) async {
    final uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${at.latitude},${at.longitude}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  String _fmtDur(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return m > 0 ? '$m min ${s.toString().padLeft(2, '0')} s' : '$s s';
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
    for (var i = 0; i < _stops.length; i++) {
      final s = _stops[i];
      markers.add(Marker(
        markerId: MarkerId('stop$i'),
        position: s.at,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
        infoWindow: InfoWindow(
            title: 'Parada ${i + 1}',
            snippet: '${hhmm(toMadrid(s.start))}–${hhmm(toMadrid(s.end))} · ${_fmtDur(s.dur)}'),
      ));
    }
    if (_pts.length >= 2) {
      polylines.add(Polyline(
        polylineId: const PolylineId('ruta'),
        points: _pts,
        width: 5,
        color: const Color(0xFF2BA84A),
      ));
    }
    final matricula = (d.attributes['instMatricula'] as String?) ?? '';
    final title = matricula.isNotEmpty ? matricula : (d.name.isEmpty ? d.uniqueId : d.name);

    return Scaffold(
      appBar: AppBar(title: Text('Recorrido · $title')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                Row(children: [
                  Expanded(child: _dateBtn('Desde', _from, () => _pickDate(true))),
                  const SizedBox(width: 6),
                  _timeBtn(_from, () => _pickTime(true)),
                ]),
                const SizedBox(height: 6),
                Row(children: [
                  Expanded(child: _dateBtn('Hasta', _to, () => _pickDate(false))),
                  const SizedBox(width: 6),
                  _timeBtn(_to, () => _pickTime(false)),
                ]),
                const SizedBox(height: 6),
                FilledButton.icon(
                  onPressed: _loading ? null : _load,
                  icon: const Icon(Icons.search),
                  label: const Text('Ver recorrido'),
                ),
                const SizedBox(height: 4),
                Text(
                    '${_km.toStringAsFixed(1)} km · ${_pts.length} puntos · ${_stops.length} paradas · hora de España',
                    style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
          if (_err != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(_err!, style: const TextStyle(color: Colors.red)),
            ),
          Expanded(
            flex: 3,
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: const CameraPosition(target: LatLng(40.4, -3.7), zoom: 5),
                  markers: markers,
                  polylines: polylines,
                  onMapCreated: (c) => _controller = c,
                ),
                if (_loading) const Center(child: CircularProgressIndicator()),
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
          Expanded(
            flex: 2,
            child: _stops.isEmpty
                ? const Center(child: Text('Sin paradas de 2 min o más.'))
                : ListView.builder(
                    itemCount: _stops.length,
                    itemBuilder: (_, i) {
                      final s = _stops[i];
                      return ListTile(
                        dense: true,
                        leading: CircleAvatar(
                            radius: 13,
                            backgroundColor: Colors.orange,
                            child: Text('${i + 1}',
                                style: const TextStyle(fontSize: 12, color: Colors.white))),
                        title: Text(
                            '${hhmm(toMadrid(s.start))} – ${hhmm(toMadrid(s.end))} · parado ${_fmtDur(s.dur)}'),
                        subtitle: Text(dmy(toMadrid(s.start))),
                        trailing: TextButton(
                          onPressed: () => _openMaps(s.at),
                          child: const Text('Google Maps'),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _dateBtn(String label, DateTime v, VoidCallback onTap) => OutlinedButton(
        onPressed: onTap,
        child: Align(alignment: Alignment.centerLeft, child: Text('$label: ${dmy(v)}')),
      );

  Widget _timeBtn(DateTime v, VoidCallback onTap) =>
      OutlinedButton(onPressed: onTap, child: Text(hhmm(v)));
}
