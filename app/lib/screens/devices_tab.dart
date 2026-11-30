import 'package:flutter/material.dart';
import '../traccar.dart';
import '../models.dart';
import 'device_screen.dart';
import 'history_screen.dart';
import 'install_screen.dart';
import 'tech_sheet_screen.dart';
import 'share_screen.dart';

class DevicesTab extends StatelessWidget {
  final Traccar api;
  final List<Device> devices;
  final Map<int, Pos> pos;
  final Set<int> visible;
  final void Function(int id) onToggle;
  const DevicesTab({
    super.key,
    required this.api,
    required this.devices,
    required this.pos,
    required this.visible,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Equipos'), automaticallyImplyLeading: false),
      body: devices.isEmpty
          ? const Center(child: Text('Cargando equipos…'))
          : ListView(
              children: [
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                      'Toca el ojo para mostrar u ocultar cada equipo en el mapa.',
                      style: TextStyle(fontSize: 12, color: Colors.grey)),
                ),
                ...devices.map((d) => _tile(context, d)),
              ],
            ),
    );
  }

  Widget _tile(BuildContext context, Device d) {
    final p = pos[d.id];
    final online = d.status == 'online';
    final shown = visible.contains(d.id);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: ListTile(
        leading: Icon(Icons.gps_fixed, color: online ? Colors.green : Colors.grey),
        title: Text(d.name.isEmpty ? d.uniqueId : d.name),
        subtitle: Text(_sub(d, p)),
        onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) =>
                    DeviceScreen(api: api, device: d, initialPos: p))),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: shown ? 'Ocultar del mapa' : 'Ver en el mapa',
              icon: Icon(shown ? Icons.visibility : Icons.visibility_off,
                  color: shown ? const Color(0xFF2BA84A) : Colors.grey),
              onPressed: () => onToggle(d.id),
            ),
            PopupMenuButton<String>(
              onSelected: (v) {
                Widget? dest;
                switch (v) {
                  case 'detalle':
                    dest = DeviceScreen(api: api, device: d, initialPos: p);
                    break;
                  case 'historial':
                    dest = HistoryScreen(api: api, device: d);
                    break;
                  case 'instalacion':
                    dest = InstallScreen(api: api, device: d);
                    break;
                  case 'ficha':
                    dest = TechSheetScreen(api: api, device: d);
                    break;
                  case 'compartir':
                    dest = ShareScreen(devices: devices);
                    break;
                }
                if (dest != null) {
                  Navigator.push(
                      context, MaterialPageRoute(builder: (_) => dest!));
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'detalle', child: Text('Detalle')),
                PopupMenuItem(value: 'historial', child: Text('Historial')),
                PopupMenuItem(value: 'instalacion', child: Text('Instalación')),
                PopupMenuItem(value: 'ficha', child: Text('Ficha técnica')),
                PopupMenuItem(value: 'compartir', child: Text('Compartir')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _sub(Device d, Pos? p) {
    if (p == null) return d.status;
    final parts = <String>['${p.kmh.round()} km/h'];
    if (p.sats != null) parts.add('GPS ${p.sats} sat');
    if (!p.valid) parts.add('sin señal GPS');
    parts.add(d.status == 'online' ? 'en línea' : 'sin conexión');
    return parts.join(' · ');
  }
}
