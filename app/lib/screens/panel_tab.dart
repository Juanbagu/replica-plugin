import 'package:flutter/material.dart';
import '../traccar.dart';
import '../models.dart';
import 'create_user_screen.dart';
import 'share_screen.dart';
import 'admin_users_screen.dart';

/// Panel de superusuario: usuarios reales del servidor y alta de subusuarios.
class PanelTab extends StatefulWidget {
  final Traccar api;
  final List<Device> devices;
  const PanelTab({super.key, required this.api, required this.devices});
  @override
  State<PanelTab> createState() => _PanelTabState();
}

class _PanelTabState extends State<PanelTab> {
  bool? _admin;
  List<AppUser> _users = [];
  String? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final admin = await widget.api.isAdmin();
      final users = admin ? await widget.api.users() : <AppUser>[];
      if (!mounted) return;
      setState(() {
        _admin = admin;
        _users = users;
        _err = null;
      });
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    }
  }

  Future<void> _create() async {
    final ok = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
            builder: (_) => CreateUserScreen(api: widget.api, devices: widget.devices)));
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.devices.length;
    final online = widget.devices.where((d) => d.status == 'online').length;
    return Scaffold(
      appBar: AppBar(
          title: const Text('Panel (superusuario)'),
          automaticallyImplyLeading: false,
          actions: [
            IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
          ]),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Row(children: [
            _kpi('$total', 'Equipos'),
            const SizedBox(width: 8),
            _kpi('$online', 'En línea'),
            const SizedBox(width: 8),
            _kpi('${_users.length}', 'Usuarios'),
          ]),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AdminUsersScreen())),
            icon: const Icon(Icons.manage_accounts),
            label: const Text('Gestionar usuarios de la app'),
          ),
          const SizedBox(height: 12),
          if (_err != null)
            Text('Error: $_err', style: const TextStyle(color: Colors.red)),
          if (_admin == false)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                    'Esta cuenta no es administradora: no puede crear ni ver usuarios. Entra con la cuenta de superusuario.'),
              ),
            ),
          if (_admin == true) ...[
            const Text('Usuarios y subusuarios',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            if (_users.isEmpty)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text('Todavía no hay subusuarios.'),
              ),
            ..._users.where((u) => !u.admin).map((u) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: Text(u.name.isEmpty ? u.email : u.name),
                    subtitle: Text(u.email),
                    trailing: Chip(
                        label: Text(u.readonly ? 'Usuario final' : 'Gestor')),
                  ),
                )),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _create,
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Crear subusuario'),
            ),
          ],
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => ShareScreen(devices: widget.devices))),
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
