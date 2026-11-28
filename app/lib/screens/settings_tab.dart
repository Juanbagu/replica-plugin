import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'login_screen.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});
  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  bool _keep = true;
  bool _twofa = false;
  int _mapProvider = 0; // 0 = Google, 1 = OSM

  Future<void> _logout() async {
    try {
      await const FlutterSecureStorage().deleteAll();
    } catch (_) {}
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes'), automaticallyImplyLeading: false),
      body: ListView(
        children: [
          const ListTile(
            title: Text('Proveedor de mapa'),
            subtitle: Text('Por defecto: Google Maps'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Google Maps')),
                ButtonSegment(value: 1, label: Text('OpenStreetMap')),
              ],
              selected: {_mapProvider},
              onSelectionChanged: (s) => setState(() => _mapProvider = s.first),
            ),
          ),
          const Divider(),
          SwitchListTile(
            title: const Text('Mantener sesión iniciada'),
            subtitle: const Text('No te desconecta en segundo plano'),
            value: _keep,
            onChanged: (v) => setState(() => _keep = v),
          ),
          SwitchListTile(
            title: const Text('Verificación en 2 pasos (2FA)'),
            value: _twofa,
            onChanged: (v) => setState(() => _twofa = v),
          ),
          const ListTile(
            leading: Icon(Icons.language),
            title: Text('Idioma'),
            subtitle: Text('Español'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Cerrar sesión',
                style: TextStyle(color: Colors.red)),
            onTap: _logout,
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('GeoFleet · piloto v0.2',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
