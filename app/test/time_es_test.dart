import 'package:flutter_test/flutter_test.dart';
import 'package:geofleet/time_es.dart';

void main() {
  test('invierno: UTC+1', () {
    expect(hhmm(toMadrid(DateTime.utc(2026, 1, 15, 12, 0))), '13:00');
  });
  test('verano: UTC+2', () {
    expect(hhmm(toMadrid(DateTime.utc(2026, 7, 15, 12, 0))), '14:00');
  });
  test('cambio a verano (último domingo de marzo 2026 = 29/03, 01:00 UTC)', () {
    expect(hhmm(toMadrid(DateTime.utc(2026, 3, 29, 0, 59))), '01:59'); // aún invierno
    expect(hhmm(toMadrid(DateTime.utc(2026, 3, 29, 1, 1))), '03:01');  // ya verano
  });
  test('cambio a invierno (último domingo de octubre 2026 = 25/10, 01:00 UTC)', () {
    expect(hhmm(toMadrid(DateTime.utc(2026, 10, 25, 0, 59))), '02:59'); // aún verano
    expect(hhmm(toMadrid(DateTime.utc(2026, 10, 25, 1, 1))), '02:01'); // ya invierno
  });
  test('fromMadrid es inverso de toMadrid en verano e invierno', () {
    for (final utc in [DateTime.utc(2026, 1, 15, 12), DateTime.utc(2026, 7, 15, 12)]) {
      expect(fromMadrid(toMadrid(utc)), utc);
    }
  });
}
