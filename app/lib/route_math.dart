import 'dart:math' as math;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'models.dart';

/// Distancia en km entre dos puntos (fórmula de Haversine).
double haversineKm(LatLng a, LatLng b) {
  const r = 6371.0;
  final dLat = (b.latitude - a.latitude) * math.pi / 180;
  final dLon = (b.longitude - a.longitude) * math.pi / 180;
  final la1 = a.latitude * math.pi / 180;
  final la2 = b.latitude * math.pi / 180;
  final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(la1) * math.cos(la2) * math.sin(dLon / 2) * math.sin(dLon / 2);
  return r * 2 * math.atan2(math.sqrt(h), math.sqrt(1 - h));
}

/// Parada detectada: tramo quieto de al menos el tiempo mínimo.
class Stop {
  final LatLng at;
  final DateTime start; // UTC
  final DateTime end; // UTC
  const Stop(this.at, this.start, this.end);
  Duration get dur => end.difference(start);
}

DateTime _time(Pos p) =>
    DateTime.parse(p.serverTime ?? p.fixTime ?? '1970-01-01T00:00:00Z');

bool _still(Pos p) => !p.motion && p.kmh < 2;

/// Paradas: tramos seguidos sin movimiento que duran al menos [minStop].
List<Stop> detectStops(List<Pos> ps, {Duration minStop = const Duration(minutes: 2)}) {
  final out = <Stop>[];
  var i = 0;
  while (i < ps.length) {
    if (!_still(ps[i])) {
      i++;
      continue;
    }
    var j = i;
    while (j + 1 < ps.length && _still(ps[j + 1])) {
      j++;
    }
    final s = Stop(LatLng(ps[i].lat, ps[i].lon), _time(ps[i]), _time(ps[j]));
    if (s.dur >= minStop) out.add(s);
    i = j + 1;
  }
  return out;
}

/// Reduce una ruta a como mucho [max] puntos para poder dibujarla sin congelar el móvil.
List<T> thin<T>(List<T> items, {int max = 2000}) {
  if (items.length <= max) return items;
  final step = (items.length / max).ceil();
  return [for (var i = 0; i < items.length; i += step) items[i]];
}
