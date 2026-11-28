import 'dart:convert';
import 'package:http/http.dart' as http;
import 'models.dart';

/// Cliente mínimo de la API de Traccar usando autenticación básica (HTTPS).
/// No guarda la contraseña: solo la cabecera de autenticación ya codificada.
class Traccar {
  final String base; // p.ej. https://demo.traccar.org
  final String auth; // 'Basic <base64(email:pass)>'

  Traccar(this.base, this.auth);

  Map<String, String> get _h => {'Authorization': auth};

  /// Comprueba las credenciales pidiendo los dispositivos. Devuelve el cliente si OK.
  static Future<Traccar?> login(String base, String email, String pass) async {
    final a = 'Basic ${base64Encode(utf8.encode('$email:$pass'))}';
    final r = await http.get(Uri.parse('$base/api/devices'),
        headers: {'Authorization': a});
    return r.statusCode == 200 ? Traccar(base, a) : null;
  }

  Future<List<Device>> devices() async {
    final r = await http.get(Uri.parse('$base/api/devices'), headers: _h);
    if (r.statusCode != 200) {
      throw Exception('Error al leer dispositivos (${r.statusCode})');
    }
    final list = jsonDecode(r.body) as List;
    return list.map((e) => Device.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Recorrido (ruta) de un dispositivo entre dos fechas ISO8601 (UTC).
  Future<List<Pos>> routeFor(int id, String fromIso, String toIso) async {
    final uri = Uri.parse('$base/api/reports/route').replace(queryParameters: {
      'deviceId': '$id',
      'from': fromIso,
      'to': toIso,
    });
    final r = await http.get(uri, headers: {..._h, 'Accept': 'application/json'});
    if (r.statusCode != 200) {
      throw Exception('Error al leer el recorrido (${r.statusCode})');
    }
    final list = jsonDecode(r.body) as List;
    return list.map((e) => Pos.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Última posición de cada dispositivo (una llamada por id, robusto).
  Future<Map<int, Pos>> positionsFor(List<int> ids) async {
    final out = <int, Pos>{};
    for (final id in ids) {
      final r = await http.get(
          Uri.parse('$base/api/positions?deviceId=$id'),
          headers: _h);
      if (r.statusCode == 200) {
        final l = jsonDecode(r.body) as List;
        if (l.isNotEmpty) {
          final p = Pos.fromJson(l.last as Map<String, dynamic>);
          out[p.deviceId] = p;
        }
      }
    }
    return out;
  }
}
