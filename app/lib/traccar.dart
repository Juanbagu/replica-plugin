import 'dart:convert';
import 'package:http/http.dart' as http;
import 'models.dart';

/// Tiempo máximo de espera por petición: evita pantallas que se quedan cargando si el servidor no responde.
const _timeout = Duration(seconds: 15);

Future<http.Response> _get(Uri u, {Map<String, String>? headers}) =>
    http.get(u, headers: headers).timeout(_timeout);
Future<http.Response> _post(Uri u, {Map<String, String>? headers, Object? body}) =>
    http.post(u, headers: headers, body: body).timeout(_timeout);
Future<http.Response> _put(Uri u, {Map<String, String>? headers, Object? body}) =>
    http.put(u, headers: headers, body: body).timeout(_timeout);
Future<http.Response> _delete(Uri u, {Map<String, String>? headers, Object? body}) =>
    http.delete(u, headers: headers, body: body).timeout(_timeout);

/// Cliente de la API de Traccar (HTTPS, autenticación básica).
/// No guarda la contraseña: solo la cabecera de autenticación ya codificada.
class Traccar {
  final String base; // p.ej. https://demo.traccar.org
  final String auth; // 'Basic <base64(email:pass)>'

  Traccar(this.base, this.auth);

  Map<String, String> get _h => {'Authorization': auth};
  Map<String, String> get _json =>
      {'Authorization': auth, 'Content-Type': 'application/json'};

  Uri _u(String path, [Map<String, String>? q]) {
    final uri = Uri.parse('$base$path');
    return q == null ? uri : uri.replace(queryParameters: q);
  }

  dynamic _decode(http.Response r, String what) {
    if (r.statusCode < 200 || r.statusCode >= 300) {
      throw Exception('$what (error ${r.statusCode})');
    }
    return r.body.isEmpty ? null : jsonDecode(r.body);
  }

  /// Inicia sesión con la contraseña UNA sola vez y devuelve un token de 7 días.
  /// La contraseña no se guarda: la app usa solo el token (cabecera Bearer).
  /// Solo acepta servidores https, para que la contraseña nunca viaje sin cifrar.
  static Future<Traccar?> login(String base, String email, String pass) async {
    if (!base.startsWith('https://')) {
      throw Exception('El servidor debe empezar por https://');
    }
    final basic = 'Basic ${base64Encode(utf8.encode('$email:$pass'))}';
    // 7 días: Traccar no deja revocar el token desde la app; un token robado caduca antes.
    final expires = DateTime.now().toUtc().add(const Duration(days: 7));
    final r = await _post(
      Uri.parse('$base/api/session/token'),
      headers: {'Authorization': basic},
      body: {'expiration': expires.toIso8601String()},
    );
    if (r.statusCode != 200 || r.body.trim().isEmpty) return null;
    final token = r.body.trim();
    return Traccar(base, 'Bearer $token');
  }

  // ---------- Dispositivos y posiciones ----------

  Future<List<Device>> devices() async {
    final r = await _get(_u('/api/devices'), headers: _h);
    final list = _decode(r, 'Error al leer dispositivos') as List;
    return list.map((e) => Device.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Da de alta una baliza nueva en Traccar (nombre visible + IMEI/uniqueId).
  /// El IMEI debe ser único en el servidor; si ya existe, Traccar devuelve error.
  Future<Device> createDevice(String name, String uniqueId) async {
    final r = await _post(_u('/api/devices'),
        headers: _json,
        body: jsonEncode({'name': name, 'uniqueId': uniqueId}));
    final obj = Map<String, dynamic>.from(
        _decode(r, 'Error al crear la baliza') as Map);
    return Device.fromJson(obj);
  }

  /// Recorrido de un dispositivo entre dos fechas ISO8601 (UTC).
  Future<List<Pos>> routeFor(int id, String fromIso, String toIso) async {
    final r = await _get(
        _u('/api/reports/route', {
          'deviceId': '$id',
          'from': fromIso,
          'to': toIso,
        }),
        headers: {..._h, 'Accept': 'application/json'});
    final list = _decode(r, 'Error al leer el recorrido') as List;
    return list.map((e) => Pos.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Última posición de cada dispositivo en UNA sola llamada (Traccar devuelve las de todos los equipos).
  Future<Map<int, Pos>> positionsFor(List<int> ids) async {
    final wanted = ids.toSet();
    final r = await _get(_u('/api/positions'), headers: _h);
    final list = _decode(r, 'Error al leer posiciones') as List;
    final out = <int, Pos>{};
    for (final e in list) {
      final p = Pos.fromJson(e as Map<String, dynamic>);
      if (wanted.contains(p.deviceId)) out[p.deviceId] = p;
    }
    return out;
  }

  /// Cambia el nombre visible del dispositivo al que elija el usuario.
  /// Relee el equipo antes de guardar para no pisar otros cambios. Traccar
  /// exige enviar el objeto completo en el PUT.
  Future<void> renameDevice(Device d, String name) async {
    final current = await _get(_u('/api/devices/${d.id}'), headers: _h);
    final obj = Map<String, dynamic>.from(
        _decode(current, 'Error al leer el equipo') as Map);
    obj['name'] = name;
    final r = await _put(_u('/api/devices/${d.id}'),
        headers: _json, body: jsonEncode(obj));
    _decode(r, 'Error al cambiar el nombre');
  }

  /// Guarda atributos del dispositivo (instalación, alertas...). Traccar exige el objeto completo.
  Future<void> saveDeviceAttributes(Device d, Map<String, dynamic> extra) async {
    final current = await _get(_u('/api/devices/${d.id}'), headers: _h);
    final obj = Map<String, dynamic>.from(
        _decode(current, 'Error al leer el equipo') as Map);
    final attrs = Map<String, dynamic>.from((obj['attributes'] as Map?) ?? {});
    attrs.addAll(extra);
    obj['attributes'] = attrs;
    final r = await _put(_u('/api/devices/${d.id}'),
        headers: _json, body: jsonEncode(obj));
    _decode(r, 'Error al guardar el equipo');
  }

  // ---------- Comandos al dispositivo (SMS/GPRS vía servidor) ----------

  /// Envía un comando personalizado (p. ej. "TIMER,30#" o "GPSON,1#").
  Future<void> sendCommand(int deviceId, String data) async {
    final r = await _post(_u('/api/commands/send'),
        headers: _json,
        body: jsonEncode({
          'deviceId': deviceId,
          'type': 'custom',
          'attributes': {'data': data},
        }));
    _decode(r, 'Error al enviar el comando');
  }

  // ---------- Usuarios y permisos (solo administrador) ----------

  /// Devuelve true si la cuenta puede administrar usuarios.
  Future<bool> isAdmin() async {
    final r = await _get(_u('/api/users'), headers: _h);
    return r.statusCode == 200;
  }

  Future<List<AppUser>> users() async {
    final r = await _get(_u('/api/users'), headers: _h);
    final list = _decode(r, 'Error al leer usuarios') as List;
    return list.map((e) => AppUser.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Crea un usuario. role: 'final' (solo ve) o 'gestor' (permisos marcables).
  Future<int> createUser({
    required String name,
    required String email,
    required String password,
    required String role,
    bool gestorEditDevices = false,
    bool gestorHistory = true,
    bool gestorCommands = false,
  }) async {
    final body = role == 'final'
        ? {
            'name': name,
            'email': email,
            'password': password,
            'readonly': true, // no puede modificar nada
            'deviceReadonly': true,
            'disableReports': false,
            'limitCommands': true,
          }
        : {
            'name': name,
            'email': email,
            'password': password,
            'readonly': false,
            'deviceReadonly': !gestorEditDevices,
            'disableReports': !gestorHistory,
            'limitCommands': !gestorCommands,
          };
    final r = await _post(_u('/api/users'),
        headers: _json, body: jsonEncode(body));
    final obj = _decode(r, 'Error al crear el usuario') as Map<String, dynamic>;
    return obj['id'] as int;
  }

  /// Asigna un dispositivo a un usuario.
  Future<void> assignDevice(int userId, int deviceId) async {
    final r = await _post(_u('/api/permissions'),
        headers: _json,
        body: jsonEncode({'userId': userId, 'deviceId': deviceId}));
    _decode(r, 'Error al asignar el equipo');
  }

  // ---------- Notificaciones (por baliza) ----------

  Future<List<Map<String, dynamic>>> notifications() async {
    final r = await _get(_u('/api/notifications'), headers: _h);
    final list = _decode(r, 'Error al leer notificaciones') as List;
    return list.cast<Map<String, dynamic>>();
  }

  /// Devuelve el id de una notificación de ese tipo (la crea si no existe).
  Future<int> ensureNotification(String type) async {
    final existing = (await notifications())
        .where((n) => n['type'] == type)
        .toList();
    if (existing.isNotEmpty) return existing.first['id'] as int;
    final r = await _post(_u('/api/notifications'),
        headers: _json,
        body: jsonEncode({'type': type, 'always': true, 'notificators': 'web'}));
    final obj = _decode(r, 'Error al crear la notificación') as Map<String, dynamic>;
    return obj['id'] as int;
  }

  /// Activa (on) o desactiva (off) un aviso para un equipo concreto.
  Future<void> setDeviceNotification(int deviceId, String type, bool on) async {
    final nid = await ensureNotification(type);
    final body = jsonEncode({'deviceId': deviceId, 'notificationId': nid});
    final r = on
        ? await _post(_u('/api/permissions'), headers: _json, body: body)
        : await _delete(_u('/api/permissions'), headers: _json, body: body);
    _decode(r, 'Error al cambiar el aviso');
  }

  // ---------- Geocercas ----------

  Future<List<Map<String, dynamic>>> geofences() async {
    final r = await _get(_u('/api/geofences'), headers: _h);
    final list = _decode(r, 'Error al leer geocercas') as List;
    return list.cast<Map<String, dynamic>>();
  }

  /// Crea una geocerca circular y la vincula al equipo.
  Future<void> createCircleGeofence(
      int deviceId, String name, double lat, double lon, double radiusM) async {
    final r = await _post(_u('/api/geofences'),
        headers: _json,
        body: jsonEncode({
          'name': name,
          'area': 'CIRCLE ($lat $lon, ${radiusM.round()})',
        }));
    final obj = _decode(r, 'Error al crear la geocerca') as Map<String, dynamic>;
    final gid = obj['id'] as int;
    final p = await _post(_u('/api/permissions'),
        headers: _json,
        body: jsonEncode({'deviceId': deviceId, 'geofenceId': gid}));
    _decode(p, 'Error al vincular la geocerca');
  }
}
