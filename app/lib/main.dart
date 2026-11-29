import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'traccar.dart';
import 'app_shell.dart';
import 'screens/login_screen.dart';

void main() => runApp(const GeoFleetApp());

class GeoFleetApp extends StatelessWidget {
  const GeoFleetApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GeoFleet',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF2BA84A),
        useMaterial3: true,
      ),
      home: const _Boot(),
    );
  }
}

class _Boot extends StatefulWidget {
  const _Boot();
  @override
  State<_Boot> createState() => _BootState();
}

class _BootState extends State<_Boot> {
  final _storage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    String? base, auth;
    try {
      base = await _storage.read(key: 'base');
      auth = await _storage.read(key: 'auth');
    } catch (_) {}
    if (!mounted) return;
    // Solo se reutiliza la sesión si el servidor guardado sigue en la lista
    // permitida: cierra el uso de una sesión vieja de un servidor no autorizado.
    final valido = base != null && auth != null && kAllowedServers.contains(base);
    final next = valido ? AppShell(api: Traccar(base!, auth!)) : const LoginScreen();
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => next));
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
