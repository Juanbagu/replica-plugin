import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'models.dart';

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

  /// Procesa un refresco de datos y notifica las transiciones relevantes.
  /// No hace nada hasta tener un estado previo con el que comparar (así no
  /// dispara un aviso en el primer sondeo nada más abrir la app).
  static Future<void> process(List<Device> devices, Map<int, Pos> pos) async {
    if (!_ready) return;
    for (final d in devices) {
      final enabled = ((d.attributes['alertas'] as String?) ?? '')
          .split(',')
          .where((s) => s.isNotEmpty)
          .toSet();
      if (enabled.isEmpty) continue;
      final name = d.name.isEmpty ? d.uniqueId : d.name;

      // Cobertura (online/offline) según el estado del equipo en Traccar.
      final online = d.status == 'online';
      final prevOnline = _online[d.id];
      if (prevOnline != null && prevOnline != online) {
        if (!online && enabled.contains('deviceOffline')) {
          await _show('📴 $name', 'Sin cobertura: ha dejado de reportar.');
        } else if (online && enabled.contains('deviceOnline')) {
          await _show('📶 $name', 'De nuevo en línea.');
        }
      }
      _online[d.id] = online;

      // Movimiento / parada, con histéresis para no parpadear por el jitter:
      // pasa a "en marcha" a partir de 6 km/h; a "parada" por debajo de 2 km/h
      // y sin bandera de movimiento. Entre medias se mantiene el estado previo.
      final p = pos[d.id];
      if (p != null && p.hasFix) {
        final prev = _moving[d.id];
        var moving = prev ?? false;
        if (p.kmh >= 6) {
          moving = true;
        } else if (p.kmh <= 2 && !p.motion) {
          moving = false;
        }
        if (prev != null && prev != moving) {
          if (moving && enabled.contains('deviceStarted')) {
            await _show('🚗 $name', 'Se ha puesto en marcha (${p.kmh.round()} km/h).');
          } else if (!moving && enabled.contains('deviceStopped')) {
            await _show('🅿️ $name', 'Se ha detenido.');
          }
        }
        _moving[d.id] = moving;
      }
    }
  }
}
