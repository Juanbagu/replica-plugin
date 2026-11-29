/// Hora de España (Europe/Madrid) sin depender de zonas horarias del sistema.
/// Regla UE: horario de verano desde el último domingo de marzo (01:00 UTC)
/// hasta el último domingo de octubre (01:00 UTC).

DateTime _lastSunday(int year, int month) {
  // último domingo del mes, a las 01:00 UTC
  final last = DateTime.utc(year, month + 1, 0); // día 0 = último día del mes
  final back = last.weekday % 7; // domingo = 7 % 7 = 0
  return DateTime.utc(year, month, last.day - back, 1);
}

bool _isDstUtc(DateTime utc) {
  final start = _lastSunday(utc.year, 3);
  final end = _lastSunday(utc.year, 10);
  return utc.isAfter(start) && utc.isBefore(end);
}

/// Convierte un instante UTC a hora de España (devuelve un DateTime "local" con esa hora).
DateTime toMadrid(DateTime utc) {
  final u = utc.toUtc();
  final off = _isDstUtc(u) ? 2 : 1;
  return DateTime.utc(u.year, u.month, u.day, u.hour + off, u.minute, u.second);
}

/// Convierte una fecha/hora elegida en España (hora de pared) a UTC real.
DateTime fromMadrid(DateTime local) {
  // estimación inicial con +1 y corrección si cae en verano
  final guess = DateTime.utc(local.year, local.month, local.day, local.hour - 1,
      local.minute, local.second);
  final off = _isDstUtc(guess) ? 2 : 1;
  return DateTime.utc(local.year, local.month, local.day, local.hour - off,
      local.minute, local.second);
}

String hhmm(DateTime madrid) =>
    '${madrid.hour.toString().padLeft(2, '0')}:${madrid.minute.toString().padLeft(2, '0')}';

String dmy(DateTime madrid) =>
    '${madrid.day.toString().padLeft(2, '0')}/${madrid.month.toString().padLeft(2, '0')}/${madrid.year}';

/// Fecha y hora completas en hora de España a partir de un instante UTC.
String stamp(DateTime utc) => '${dmy(toMadrid(utc))} ${hhmm(toMadrid(utc))}';
