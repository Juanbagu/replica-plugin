import 'dart:async';
import 'dart:convert';
import 'dart:ui' show DartPluginRegistrant;
import 'package:flutter/widgets.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'supabase_config.dart';
import 'models.dart';
import 'notifier.dart';

/// Canal de la notificación fija del servicio (obligatoria para un servicio en
/// primer plano en Android). El canal de los avisos reales es 'geofleet_alertas'.
const _fgChannel = 'geofleet_fg';
const _alertChannel = 'geofleet_alertas';

/// Configura y arranca el servicio en segundo plano. Con la app cerrada del todo
/// Samsung puede matarlo: por eso la app avisa de mantenerlo activo y de quitar
/// la optimización de batería.
Future<void> initBackgroundService() async {
  final fln = FlutterLocalNotificationsPlugin();
  const fg = AndroidNotificationChannel(_fgChannel, 'GeoFleet activo',
      description: 'Vigila las balizas en segundo plano',
      importance: Importance.low);
  await fln
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(fg);

  final service = FlutterBackgroundService();
  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: false, // se activa a mano desde Alertas, no al abrir
      isForegroundMode: true,
      notificationChannelId: _fgChannel,
      initialNotificationTitle: 'GeoFleet',
      initialNotificationContent: 'Vigilando tus balizas',
      foregroundServiceNotificationId: 8888,
    ),
    iosConfiguration: IosConfiguration(autoStart: false, onForeground: onStart),
  );
}

/// Arranca el servicio en segundo plano (desde el botón de Alertas).
Future<bool> startBackground() async {
  try {
    final s = FlutterBackgroundService();
    if (!(await s.isRunning())) await s.startService();
    return true;
  } catch (_) {
    return false;
  }
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);

  final fln = FlutterLocalNotificationsPlugin();
  const init = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'));
  await fln.initialize(init);
  const alert = AndroidNotificationChannel(_alertChannel, 'Alertas de balizas',
      description: 'Avisos de arranque, parada y cobertura',
      importance: Importance.high);
  await fln
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(alert);

  final moving = <int, bool>{};
  final online = <int, bool>{};

  Future<void> tick() async {
    try {
      final client = Supabase.instance.client;
      final session = client.auth.currentSession;
      if (session == null) return;
      final prof = await client
          .from('profiles')
          .select('role')
          .eq('id', session.user.id)
          .maybeSingle();
      final role = prof?['role'] as String?;

      List<Device> devices;
      final pos = <int, Pos>{};
      if (role == 'superadmin') {
        final cred = await client
            .from('traccar_credentials')
            .select('base_url, auth')
            .eq('id', 1)
            .maybeSingle();
        if (cred == null) return;
        final base = cred['base_url'] as String;
        final auth = cred['auth'] as String;
        final h = {'Authorization': auth};
        final dres = await http
            .get(Uri.parse('$base/api/devices'), headers: h)
            .timeout(const Duration(seconds: 15));
        final pres = await http
            .get(Uri.parse('$base/api/positions'), headers: h)
            .timeout(const Duration(seconds: 15));
        if (dres.statusCode != 200 || pres.statusCode != 200) return;
        devices = (jsonDecode(dres.body) as List)
            .map((e) => Device.fromJson(e as Map<String, dynamic>))
            .toList();
        for (final e in (jsonDecode(pres.body) as List)) {
          final p = Pos.fromJson(e as Map<String, dynamic>);
          pos[p.deviceId] = p;
        }
      } else {
        final d =
            await client.functions.invoke('traccar-live', body: {'action': 'devices'});
        final p = await client.functions
            .invoke('traccar-live', body: {'action': 'positions'});
        devices = (d.data as List)
            .map((e) => Device.fromJson(e as Map<String, dynamic>))
            .toList();
        for (final e in (p.data as List)) {
          final ps = Pos.fromJson(e as Map<String, dynamic>);
          pos[ps.deviceId] = ps;
        }
      }

      for (final m in computeAlerts(devices, pos, moving, online)) {
        await fln.show(
          DateTime.now().millisecondsSinceEpoch ~/ 1000 & 0x7fffffff,
          m.title,
          m.body,
          const NotificationDetails(
            android: AndroidNotificationDetails(_alertChannel, 'Alertas de balizas',
                importance: Importance.high, priority: Priority.high),
          ),
        );
      }
    } catch (_) {
      // Silencioso: un fallo de red o sesión no debe tumbar el servicio.
    }
  }

  Timer.periodic(const Duration(seconds: 45), (_) => tick());
  tick();
}
