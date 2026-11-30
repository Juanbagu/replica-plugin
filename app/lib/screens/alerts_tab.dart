import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../traccar.dart';
import '../models.dart';
import '../notifier.dart';
import '../background.dart';

/// Alertas por baliza: eliges la baliza y activas los avisos que quieres de ella.
/// Cada cambio se aplica en el servidor (notificación vinculada al equipo).
class AlertsTab extends StatefulWidget {
  final Traccar api;
  final List<Device> devices;
  const AlertsTab({super.key, required this.api, required this.devices});
  @override
  State<AlertsTab> createState() => _AlertsTabState();
}

class _AlertsTabState extends State<AlertsTab> {
  /// Tipo de Traccar -> texto para el usuario.
  static const _types = <String, String>{
    'deviceStarted': 'Arranque (se pone en marcha)',
    'deviceStopped': 'Parada',
    'deviceOverspeed': 'Exceso de velocidad',
    'geofenceEnter': 'Entra en geocerca',
    'geofenceExit': 'Sale de geocerca',
    'deviceMoving': 'Movimiento no autorizado',
    'alarm': 'Batería baja / alarmas del equipo',
    'deviceOffline': 'Sin cobertura (deja de reportar)',
    'deviceOnline': 'En línea',
  };

  int? _devId;
  bool _busy = false;
  String? _err;

  /// Estado por dispositivo: tipo -> activo. Se inicializa desde el atributo del servidor.
  final Map<int, Map<String, bool>> _state = {};

  Map<String, bool> _for(Device d) {
    return _state.putIfAbsent(d.id, () {
      final saved = (d.attributes['alertas'] as String?) ?? '';
      final on = saved.split(',').where((s) => s.isNotEmpty).toSet();
      return {for (final t in _types.keys) t: on.contains(t)};
    });
  }

  Future<void> _toggle(Device d, String type, bool v) async {
    setState(() {
      _busy = true;
      _err = null;
      _for(d)[type] = v;
    });
    try {
      await widget.api.setDeviceNotification(d.id, type, v);
      final activos = _for(d).entries.where((e) => e.value).map((e) => e.key).join(',');
      await widget.api.saveDeviceAttributes(d, {'alertas': activos});
      if (mounted) setState(() => _busy = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _for(d)[type] = !v; // revertir si el servidor no lo aceptó
          _busy = false;
          _err = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final devs = widget.devices;
    _devId ??= devs.isNotEmpty ? devs.first.id : null;
    final sel = devs.where((d) => d.id == _devId).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Alertas'), automaticallyImplyLeading: false),
      body: devs.isEmpty
          ? const Center(child: Text('Cargando…'))
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                const Card(
                  color: Color(0x1A2BA84A),
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                        '🔔 Elige la baliza y activa los avisos que quieres de ella. Cada baliza guarda los suyos en el servidor.'),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final ok = await Notifier.test();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(ok
                            ? 'Notificación de prueba enviada.'
                            : 'Activa el permiso de notificaciones en los ajustes del móvil.')));
                  },
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: const Text('Probar notificación'),
                ),
                Card(
                  color: const Color(0x14FF9800),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                            '⚠️ Avisos en segundo plano',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        const Text(
                            'Pulsa este botón para activar el aviso en segundo plano. Verás una notificación fija "GeoFleet · Vigilando tus balizas": mientras esté ahí, los avisos saltan aunque la app esté minimizada o cerrada. Hay que permitir quitar la optimización de batería; en Samsung, si no, el sistema lo detiene.',
                            style: TextStyle(fontSize: 12)),
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          onPressed: () async {
                            await Permission.ignoreBatteryOptimizations.request();
                            final ok = await startBackground();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(ok
                                    ? 'Servicio en segundo plano activado.'
                                    : 'No se pudo activar el servicio en segundo plano.')));
                          },
                          icon: const Icon(Icons.play_circle_outline),
                          label: const Text('Activar avisos en segundo plano'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                DropdownButtonFormField<int>(
                  value: _devId,
                  decoration: const InputDecoration(
                      labelText: 'Baliza', border: OutlineInputBorder()),
                  items: devs
                      .map((d) => DropdownMenuItem(
                          value: d.id,
                          child: Text(d.name.isEmpty ? d.uniqueId : d.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _devId = v),
                ),
                if (_err != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('No se pudo guardar: $_err',
                        style: const TextStyle(color: Colors.red)),
                  ),
                const SizedBox(height: 8),
                if (sel.isNotEmpty)
                  ..._types.entries.map((e) => SwitchListTile(
                        dense: true,
                        title: Text(e.value),
                        value: _for(sel.first)[e.key] ?? false,
                        onChanged: _busy ? null : (v) => _toggle(sel.first, e.key, v),
                      )),
              ],
            ),
    );
  }
}
