import 'package:flutter/material.dart';
import '../traccar.dart';
import '../models.dart';
import 'share_screen.dart';
import 'admin_users_screen.dart';

/// Panel del superadmin: resumen y accesos a la gestión de usuarios y balizas.
class PanelTab extends StatelessWidget {
  final Traccar api;
  final List<Device> devices;
  const PanelTab({super.key, required this.api, required this.devices});

  @override
  Widget build(BuildContext context) {
    final total = devices.length;
    final online = devices.where((d) => d.status == 'online').length;
    return Scaffold(
      appBar: AppBar(
          title: const Text('Panel (superadmin)'),
          automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Row(children: [
            _kpi('$total', 'Equipos'),
            const SizedBox(width: 8),
            _kpi('$online', 'En línea'),
          ]),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => AdminUsersScreen(api: api, devices: devices))),
            icon: const Icon(Icons.manage_accounts),
            label: const Text('Usuarios y balizas'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => ShareScreen(devices: devices))),
            icon: const Icon(Icons.link),
            label: const Text('Compartir acceso (enlace temporal)'),
          ),
        ],
      ),
    );
  }

  Widget _kpi(String v, String l) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Text(v,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              Text(l, style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ]),
          ),
        ),
      );
}
