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

/// Paradas por posición: la baliza se queda dentro de [radiusM] metros durante
/// al menos [minStop]. Se basa en dónde está, no en la velocidad ni en el flag
/// de movimiento (un coche parado da "velocidad fantasma" y el flag es ruidoso),
/// así que detecta la parada aunque el equipo siga reportando con jitter de GPS.
List<Stop> detectStops(List<Pos> ps,
    {Duration minStop = const Duration(minutes: 2), double radiusM = 70}) {
  final out = <Stop>[];
  var i = 0;
  while (i < ps.length) {
    final anchor = LatLng(ps[i].lat, ps[i].lon);
    var j = i;
    // Agrupa los puntos siguientes que no se alejan más de radiusM del inicio.
    while (j + 1 < ps.length &&
        haversineKm(anchor, LatLng(ps[j + 1].lat, ps[j + 1].lon)) * 1000 <= radiusM) {
      j++;
    }
    if (j > i) {
      final s = Stop(anchor, _time(ps[i]), _time(ps[j]));
      if (s.dur >= minStop) {
        out.add(s);
        i = j + 1;
        continue;
      }
    }
    i++;
  }
  return out;
}

/// Reduce una ruta a como mucho [max] puntos para poder dibujarla sin congelar el móvil.
List<T> thin<T>(List<T> items, {int max = 2000}) {
  if (items.length <= max) return items;
  final step = (items.length / max).ceil();
  return [for (var i = 0; i < items.length; i += step) items[i]];
}
