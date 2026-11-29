/// Modelos de datos de Traccar (dispositivo, posición y usuario).

class Device {
  final int id;
  final String name;
  final String uniqueId; // IMEI
  final String status; // online / offline / unknown
  final int? positionId;
  final String? lastUpdate;
  /// Atributos guardados en Traccar (instalación, alertas, etc.).
  final Map<String, dynamic> attributes;
  /// Objeto completo tal como lo devuelve Traccar (necesario para PUT).
  final Map<String, dynamic> raw;

  Device({
    required this.id,
    required this.name,
    required this.uniqueId,
    required this.status,
    this.positionId,
    this.lastUpdate,
    this.attributes = const {},
    this.raw = const {},
  });

  factory Device.fromJson(Map<String, dynamic> j) => Device(
        id: j['id'] as int,
        name: (j['name'] ?? '') as String,
        uniqueId: (j['uniqueId'] ?? '') as String,
        status: (j['status'] ?? 'unknown') as String,
        positionId: j['positionId'] as int?,
        lastUpdate: j['lastUpdate'] as String?,
        attributes: (j['attributes'] as Map?)?.cast<String, dynamic>() ?? {},
        raw: j,
      );
}

class Pos {
  final int deviceId;
  final double lat;
  final double lon;
  final double speedKn; // Traccar entrega la velocidad en nudos
  final bool valid; // true solo con fix GPS real
  final String? fixTime;
  final String? serverTime;
  final Map<String, dynamic> attr;

  Pos({
    required this.deviceId,
    required this.lat,
    required this.lon,
    required this.speedKn,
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
        valid: (j['valid'] as bool?) ?? false,
        fixTime: j['fixTime'] as String?,
        serverTime: j['serverTime'] as String?,
        attr: (j['attributes'] as Map?)?.cast<String, dynamic>() ?? {},
      );

  double get kmh => speedKn * 1.852; // nudos -> km/h
  int? get sats => attr['sat'] is int ? attr['sat'] as int : null;
  bool get motion => attr['motion'] == true;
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
