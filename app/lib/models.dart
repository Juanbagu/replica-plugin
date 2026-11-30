/// Modelos de datos de Traccar (dispositivo, posición y usuario).

class Device {
  final int id;
  final String name;
  final String uniqueId; // IMEI
  final String status; // online / offline / unknown
  /// Atributos guardados en Traccar (instalación, alertas, etc.).
  final Map<String, dynamic> attributes;
  /// Objeto completo tal como lo devuelve Traccar (necesario para PUT).
  final Map<String, dynamic> raw;

  Device({
    required this.id,
    required this.name,
    required this.uniqueId,
    required this.status,
    this.attributes = const {},
    this.raw = const {},
  });

  factory Device.fromJson(Map<String, dynamic> j) => Device(
        id: j['id'] as int,
        name: (j['name'] ?? '') as String,
        uniqueId: (j['uniqueId'] ?? '') as String,
        status: (j['status'] ?? 'unknown') as String,
        attributes: (j['attributes'] as Map?)?.cast<String, dynamic>() ?? {},
        raw: j,
      );
}

class Pos {
  final int deviceId;
  final double lat;
  final double lon;
  final double speedKn; // Traccar entrega la velocidad en nudos
  final double course; // rumbo en grados (0-360), hacia dónde apunta el equipo
  final bool valid; // true solo con fix GPS real
  final String? fixTime;
  final String? serverTime;
  final Map<String, dynamic> attr;

  Pos({
    required this.deviceId,
    required this.lat,
    required this.lon,
    required this.speedKn,
    this.course = 0,
    required this.valid,
    this.fixTime,
    this.serverTime,
    required this.attr,
  });

  factory Pos.fromJson(Map<String, dynamic> j) => Pos(
        deviceId: j['deviceId'] as int,
        lat: (j['latitude'] as num).toDouble(),
        lon: (j['longitude'] as num).toDouble(),
        speedKn: (j['speed'] as num?)?.toDouble() ?? 0,
        course: (j['course'] as num?)?.toDouble() ?? 0,
        valid: (j['valid'] as bool?) ?? false,
        fixTime: j['fixTime'] as String?,
        serverTime: j['serverTime'] as String?,
        attr: (j['attributes'] as Map?)?.cast<String, dynamic>() ?? {},
      );

  /// Posición real: fix GPS válido y no el 0,0 que llega cuando no hay señal.
  bool get hasFix => valid && lat != 0;
  double get kmh => speedKn * 1.852; // nudos -> km/h
  int? get sats => attr['sat'] is int ? attr['sat'] as int : null;
  bool get motion => attr['motion'] == true;

  /// Batería en porcentaje (0-100) si el equipo la reporta; si no, null.
  int? get batteryPct {
    final b = attr['batteryLevel'];
    return b is num ? b.round() : null;
  }

  /// Instante real de la posición en UTC. Algunos equipos GT06 mandan la hora
  /// con un desfase fijo (en nuestras pruebas, 1 h por detrás). Tomamos el
  /// momento del fix y le sumamos el desfase redondeado a horas respecto a la
  /// hora del servidor, que sí es fiable: así la hora sale correcta tanto en
  /// tiempo real como en puntos que llegaron con retraso. Si solo hay una de
  /// las dos marcas de tiempo, usamos la que haya.
  DateTime? get whenUtc {
    final s = serverTime == null ? null : DateTime.tryParse(serverTime!);
    final f = fixTime == null ? null : DateTime.tryParse(fixTime!);
    if (s != null && f != null) {
      final offH = (s.difference(f).inMinutes / 60).round();
      return f.toUtc().add(Duration(hours: offH));
    }
    return (s ?? f)?.toUtc();
  }
}

class AppUser {
  final int id;
  final String name;
  final String email;
  final bool admin;
  final bool readonly;

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.admin,
    required this.readonly,
  });

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'] as int,
        name: (j['name'] ?? '') as String,
        email: (j['email'] ?? '') as String,
        admin: (j['administrator'] ?? false) as bool,
        readonly: (j['readonly'] ?? false) as bool,
      );
}
