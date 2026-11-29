import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../traccar.dart';
import '../models.dart';
import '../time_es.dart';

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

/// Parada detectada: tramo quieto de al menos [minStop].
class _Stop {
  final LatLng at;
  final DateTime start; // UTC
  final DateTime end; // UTC
  _Stop(this.at, this.start, this.end);
  Duration get dur => end.difference(start);
}

class HistoryScreen extends StatefulWidget {
  final Traccar api;
  final Device device;
  const HistoryScreen({super.key, required this.api, required this.device});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const _minStop = Duration(minutes: 2);

  GoogleMapController? _controller;
  List<LatLng> _pts = [];
  List<_Stop> _stops = [];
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
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final fromUtc = fromMadrid(_from);
      final toUtc = fromMadrid(_to);
      final pts = await widget.api.routeFor(
          widget.device.id, fromUtc.toIso8601String(), toUtc.toIso8601String());

      final list = <LatLng>[];
      double km = 0;
      LatLng? prev;
      final valid = <Pos>[];
      for (final p in pts) {
        if (p.valid && p.lat != 0) {
          valid.add(p);
          final c = LatLng(p.lat, p.lon);
          if (prev != null) km += _haversineKm(prev, c);
          list.add(c);
          prev = c;
        }
      }
      final stops = _detectStops(valid);

      if (!mounted) return;
      setState(() {
        _pts = list;
        _km = km;
        _stops = stops;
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

  /// Agrupa posiciones quietas (sin movimiento o ~0 km/h) y devuelve las paradas >= 2 min.
  List<_Stop> _detectStops(List<Pos> ps) {
    final out = <_Stop>[];
    int i = 0;
    while (i < ps.length) {
      bool still(Pos p) => !p.motion && p.kmh < 2;
      if (!still(ps[i])) {
        i++;
        continue;
      }
      int j = i;
      while (j + 1 < ps.length && still(ps[j + 1])) {
        j++;
      }
      final t0 = DateTime.parse(ps[i].serverTime ?? ps[i].fixTime ?? '1970-01-01T00:00:00Z');
      final t1 = DateTime.parse(ps[j].serverTime ?? ps[j].fixTime ?? '1970-01-01T00:00:00Z');
      final s = _Stop(LatLng(ps[i].lat, ps[i].lon), t0, t1);
      if (s.dur >= _minStop) out.add(s);
      i = j + 1;
    }
    return out;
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
        context: context,
        initialTime: TimeOfDay(hour: base.hour, minute: base.minute));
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
    return m > 0 ? '${m} min ${s.toString().padLeft(2, '0')} s' : '${s} s';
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
                Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _loading ? null : _load,
                      icon: const Icon(Icons.search),
                      label: const Text('Ver recorrido'),
                    ),
                  ),
                ]),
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
              child: Text('Error: $_err', style: const TextStyle(color: Colors.red)),
            ),
          Expanded(
            flex: 3,
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition:
                      const CameraPosition(target: LatLng(40.4, -3.7), zoom: 5),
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
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text('$label: ${dmy(v)}'),
        ),
      );

  Widget _timeBtn(DateTime v, VoidCallback onTap) => OutlinedButton(
        onPressed: onTap,
        child: Text(hhmm(v)),
      );
}
