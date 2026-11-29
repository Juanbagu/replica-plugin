import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../traccar.dart';
import '../app_shell.dart';
import 'login_screen.dart' show kAllowedServers;

/// Configuración única del servidor de rastreo (solo superadmin).
/// Conecta con Traccar una vez y guarda la sesión en Supabase, de forma que a
/// partir de entonces se entra con un solo login.
class TraccarSetupScreen extends StatefulWidget {
  const TraccarSetupScreen({super.key});
  @override
  State<TraccarSetupScreen> createState() => _TraccarSetupScreenState();
}

class _TraccarSetupScreenState extends State<TraccarSetupScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _loading = false;
  String? _err;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final base = kAllowedServers.first;
      final api = await Traccar.login(base, _email.text.trim(), _pass.text);
      if (api == null) {
        setState(() {
          _err = 'Usuario o contraseña de Traccar incorrectos';
          _loading = false;
        });
        return;
      }
      final client = Supabase.instance.client;
      await client.from('traccar_credentials').upsert({
        'id': 1,
        'base_url': api.base,
        'auth': api.auth,
        'updated_by': client.auth.currentUser!.id,
      });
      if (!mounted) return;
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => AppShell(api: api)));
    } catch (e) {
      setState(() {
        _err = 'No se pudo conectar: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configurar rastreo')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              const Text('Conecta el servidor de rastreo',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(
                  'Solo hace falta una vez. A partir de aquí, tú y los usuarios entraréis con un único login.\nServidor: ${kAllowedServers.first}',
                  style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 20),
              TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  decoration: const InputDecoration(
                      labelText: 'Usuario de Traccar (email)',
                      border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(
                  controller: _pass,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'Contraseña de Traccar',
                      border: OutlineInputBorder())),
              if (_err != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_err!, style: const TextStyle(color: Colors.red)),
                ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _loading ? null : _connect,
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Conectar y guardar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
