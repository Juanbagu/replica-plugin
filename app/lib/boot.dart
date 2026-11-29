import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'traccar.dart';
import 'app_shell.dart';
import 'screens/login_screen.dart';
import 'screens/auth_screen.dart';

/// Puerta de entrada de la app. Exige sesión de Supabase (identidad del usuario).
/// Sin sesión → login de Supabase. Con sesión → conexión con Traccar (GPS en vivo).
class RootGate extends StatefulWidget {
  const RootGate({super.key});
  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _decide());
  }

  void _decide() {
    final session = Supabase.instance.client.auth.currentSession;
    if (!mounted) return;
    final next = session == null ? const AuthScreen() : const TraccarGate();
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => next));
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

/// Conecta con Traccar reutilizando la sesión guardada si el servidor sigue
/// permitido; si no, pide el login de Traccar.
class TraccarGate extends StatefulWidget {
  const TraccarGate({super.key});
  @override
  State<TraccarGate> createState() => _TraccarGateState();
}

class _TraccarGateState extends State<TraccarGate> {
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
    final valido = base != null && auth != null && kAllowedServers.contains(base);
    final next = valido ? AppShell(api: Traccar(base!, auth!)) : const LoginScreen();
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => next));
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
