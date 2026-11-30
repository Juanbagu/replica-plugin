import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'models.dart';

/// Un aviso a mostrar (título + cuerpo).
class AlertMsg {
  final String title;
  final String body;
  const AlertMsg(this.title, this.body);
}

/// Lógica pura de detección de transiciones (marcha/parada/cobertura), compartida
/// entre el primer plano y el servicio en segundo plano. Muta los mapas de estado
/// [moving] y [online] y devuelve los avisos a lanzar. No muestra nada por sí sola.
List<AlertMsg> computeAlerts(List<Device> devices, Map<int, Pos> pos,
    Map<int, bool> moving, Map<int, bool> online) {
  final out = <AlertMsg>[];
  for (final d in devices) {
    final enabled = ((d.attributes['alertas'] as String?) ?? '')
        .split(',')
        .where((s) => s.isNotEmpty)
        .toSet();
    if (enabled.isEmpty) continue;
    final name = d.name.isEmpty ? d.uniqueId : d.name;

    final isOn = d.status == 'online';
    final prevOn = online[d.id];
    if (prevOn != null && prevOn != isOn) {
      if (!isOn && enabled.contains('deviceOffline')) {
        out.add(AlertMsg('📴 $name', 'Sin cobertura: ha dejado de reportar.'));
      } else if (isOn && enabled.contains('deviceOnline')) {
        out.add(AlertMsg('📶 $name', 'De nuevo en línea.'));
      }
    }
    online[d.id] = isOn;

    final p = pos[d.id];
    if (p != null && p.hasFix) {
      final prev = moving[d.id];
      var mv = prev ?? false;
      if (p.kmh >= 6) {
        mv = true;
      } else if (p.kmh <= 2 && !p.motion) {
        mv = false;
      }
      if (prev != null && prev != mv) {
        if (mv && enabled.contains('deviceStarted')) {
          out.add(AlertMsg('🚗 $name', 'Se ha puesto en marcha (${p.kmh.round()} km/h).'));
        } else if (!mv && enabled.contains('deviceStopped')) {
          out.add(AlertMsg('🅿️ $name', 'Se ha detenido.'));
        }
      }
      moving[d.id] = mv;
    }
  }
  return out;
}

/// Avisos en el propio móvil (notificaciones locales del sistema).
///
/// En el servidor demo de Traccar no se puede enviar push desde el servidor,
/// así que la app detecta los cambios por su cuenta: en cada sondeo compara el
/// estado de cada baliza (en marcha / parada / cobertura) con el anterior y,
/// cuando cambia, lanza la notificación. Respeta los avisos que el usuario haya
/// activado por baliza (atributo "alertas" del equipo en Traccar).
///
/// Funciona con la app abierta o recién minimizada. El push con la app cerrada
/// del todo requerirá servidor Traccar propio + Firebase más adelante.
class Notifier {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  // Último estado conocido por baliza, para detectar la transición.
  static final Map<int, bool> _moving = {};
  static final Map<int, bool> _online = {};

  static const _channelId = 'geofleet_alertas';

  /// Prepara el canal de notificaciones y pide permiso (Android 13+ / iOS).
  static Future<void> init() async {
    if (_ready) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _plugin.initialize(
        const InitializationSettings(android: android, iOS: ios));

    const channel = AndroidNotificationChannel(
      _channelId,
      'Alertas de balizas',
      description: 'Avisos de arranque, parada y cobertura de las balizas',
      importance: Importance.high,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // Permiso de notificaciones (Android 13+). En versiones previas no hace falta.
    final status = await Permission.notification.status;
    if (!status.isGranted) {
      await Permission.notification.request();
    }
    _ready = true;
  }

  /// Lanza una notificación de prueba para comprobar permiso y canal.
  /// Devuelve true si el permiso está concedido.
  static Future<bool> test() async {
    if (!_ready) await init();
    final granted = await Permission.notification.isGranted;
    if (!granted) await Permission.notification.request();
    await _show('🔔 Prueba de GeoFleet',
        'Si ves esto, las notificaciones funcionan correctamente.');
    return await Permission.notification.isGranted;
  }

  static Future<void> _show(String title, String body) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        'Alertas de balizas',
        channelDescription:
            'Avisos de arranque, parada y cobertura de las balizas',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    final id = DateTime.now().millisecondsSinceEpoch ~/ 1000 & 0x7fffffff;
    await _plugin.show(id, title, body, details);
  }

  /// Procesa un refresco de datos (en primer plano) y lanza los avisos.
  /// No dispara nada en el primer sondeo (no hay estado previo con el que comparar).
  static Future<void> process(List<Device> devices, Map<int, Pos> pos) async {
    if (!_ready) return;
    for (final m in computeAlerts(devices, pos, _moving, _online)) {
      await _show(m.title, m.body);
    }
  }
}
