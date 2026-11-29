import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../boot.dart';

/// Ajustes reales. Lo que aún no existe (2FA, elegir proveedor de mapa) no se muestra.
class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  Future<void> _logout(BuildContext context) async {
    try {
      await const FlutterSecureStorage().deleteAll();
    } catch (_) {}
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {}
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
        context, MaterialPageRoute(builder: (_) => const RootGate()), (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes'), automaticallyImplyLeading: false),
      body: ListView(
        children: [
          const ListTile(
            leading: Icon(Icons.map_outlined),
            title: Text('Mapa'),
            subtitle: Text('Google Maps'),
          ),
          const ListTile(
            leading: Icon(Icons.language),
            title: Text('Idioma'),
            subtitle: Text('Español'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Cerrar sesión', style: TextStyle(color: Colors.red)),
            subtitle: const Text('Borra el token guardado en este móvil'),
            onTap: () => _logout(context),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('GeoFleet · piloto v0.8',
                textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
