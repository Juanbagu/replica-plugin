import 'package:flutter/material.dart';
import '../models.dart';
import 'roles_screen.dart';
import 'share_screen.dart';

/// Panel de superusuario: resumen, clientes/subcuentas y accesos a
/// roles/permisos y a compartir enlace.
class PanelTab extends StatelessWidget {
  final List<Device> devices;
  const PanelTab({super.key, required this.devices});

  @override
  Widget build(BuildContext context) {
    final total = devices.length;
    final online = devices.where((d) => d.status == 'online').length;
    return Scaffold(
      appBar: AppBar(
          title: const Text('Panel (superusuario)'),
          automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Row(
            children: [
              _kpi(context, '$total', 'Equipos'),
              const SizedBox(width: 8),
              _kpi(context, '$online', 'En línea'),
              const SizedBox(width: 8),
              _kpi(context, '${total - online}', 'Sin conexión'),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Clientes y subcuentas',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _client(context, 'Flota Juan (principal)', 'Tú · acceso total', total),
          _client(context, 'Subcuenta · Taller Norte', 'Usuario: taller.norte', 3),
          _client(context, 'Usuario · Ana (conductora)', 'Solo su vehículo', 1),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const RolesScreen())),
            icon: const Icon(Icons.verified_user_outlined),
            label: const Text('Permisos y roles'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => ShareScreen(devices: devices))),
            icon: const Icon(Icons.link),
            label: const Text('Compartir acceso (enlace temporal)'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.person_add_alt),
                  label: const Text('Crear subcuenta'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kpi(BuildContext c, String v, String l) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Text(v,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
                Text(l, style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
        ),
      );

  Widget _client(BuildContext c, String name, String sub, int n) => Card(
        child: ListTile(
          leading: const Icon(Icons.folder_shared_outlined),
          title: Text(name),
          subtitle: Text(sub),
          trailing: Chip(label: Text('$n equipos')),
        ),
      );
}
