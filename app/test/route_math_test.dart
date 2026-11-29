import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geofleet/models.dart';
import 'package:geofleet/route_math.dart';

// Posición en un instante y un lugar. La detección de paradas se basa en la
// posición, así que el test usa coordenadas que se mueven de verdad.
Pos p(String t, double lat, double lon) => Pos(
      deviceId: 1,
      lat: lat,
      lon: lon,
      speedKn: 0,
      valid: true,
      serverTime: t,
      attr: const {},
    );

void main() {
  test('distancia Murcia-Madrid aprox 350 km', () {
    final d = haversineKm(const LatLng(37.99, -1.13), const LatLng(40.42, -3.70));
    expect(d, closeTo(350, 15));
  });
  test('detecta parada de 3 min y descarta semáforo de 20 s', () {
    // ~0,001 grados de latitud ≈ 111 m: más que el radio de parada (70 m),
    // así que al moverse se rompe el grupo.
    final ps = [
      p('2026-11-28T10:00:00Z', 38.000, -1.100), // en marcha
      p('2026-11-28T10:00:30Z', 38.001, -1.100), // en marcha
      p('2026-11-28T10:01:00Z', 38.002, -1.100), // llega y se para aquí
      p('2026-11-28T10:02:30Z', 38.002, -1.100), // sigue parado
      p('2026-11-28T10:04:00Z', 38.002, -1.100), // 3 min parado -> parada
      p('2026-11-28T10:04:30Z', 38.003, -1.100), // arranca
      p('2026-11-28T10:05:00Z', 38.004, -1.100), // en un semáforo
      p('2026-11-28T10:05:20Z', 38.004, -1.100), // 20 s -> no cuenta
      p('2026-11-28T10:05:30Z', 38.005, -1.100), // sigue
    ];
    final stops = detectStops(ps);
    expect(stops.length, 1);
    expect(stops.first.dur.inMinutes, 3);
  });
  test('thin no pasa del máximo de puntos', () {
    final list = List<int>.generate(10000, (i) => i);
    expect(thin(list, max: 2000).length, lessThanOrEqualTo(2000));
  });
}
