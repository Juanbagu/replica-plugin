import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geofleet/models.dart';
import 'package:geofleet/route_math.dart';

Pos p(String t, {bool motion = false, double kn = 0}) => Pos(
      deviceId: 1,
      lat: 38.0,
      lon: -1.1,
      speedKn: kn,
      valid: true,
      serverTime: t,
      attr: {'motion': motion},
    );

void main() {
  test('distancia Murcia-Madrid aprox 350 km', () {
    final d = haversineKm(const LatLng(37.99, -1.13), const LatLng(40.42, -3.70));
    expect(d, closeTo(350, 15));
  });
  test('detecta parada de 3 min y descarta semáforo de 20 s', () {
    final ps = [
      p('2026-11-28T10:00:00Z', motion: true, kn: 10),
      p('2026-11-28T10:01:00Z'),
      p('2026-11-28T10:04:00Z'), // 3 min quieto -> parada
      p('2026-11-28T10:04:30Z', motion: true, kn: 10),
      p('2026-11-28T10:05:00Z'),
      p('2026-11-28T10:05:20Z'), // 20 s quieto -> semáforo, no cuenta
      p('2026-11-28T10:05:30Z', motion: true, kn: 10),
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
