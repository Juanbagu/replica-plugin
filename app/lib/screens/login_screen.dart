import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../traccar.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _base = TextEditingController(text: 'https://demo.traccar.org');
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _storage = const FlutterSecureStorage();
  bool _loading = false;
  String? _err;

  Future<void> _login() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final base = _base.text.trim();
      final api = await Traccar.login(base, _email.text.trim(), _pass.text);
      if (api == null) {
        setState(() {
          _err = 'Usuario o contraseña incorrectos';
          _loading = false;
        });
        return;
      }
      await _storage.write(key: 'base', value: api.base);
      await _storage.write(key: 'auth', value: api.auth);
      if (!mounted) return;
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => HomeScreen(api: api)));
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
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_on,
                    size: 56, color: Color(0xFF2BA84A)),
                const SizedBox(height: 8),
                const Text('GeoFleet',
                    style:
                        TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                const Text('Rastreo GPS · piloto',
                    style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 24),
                TextField(
                    controller: _base,
                    decoration: const InputDecoration(
                        labelText: 'Servidor',
                        border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    decoration: const InputDecoration(
                        labelText: 'Usuario (email)',
                        border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(
                    controller: _pass,
                    obscureText: true,
                    decoration: const InputDecoration(
                        labelText: 'Contraseña',
                        border: OutlineInputBorder())),
                if (_err != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(_err!,
                        style: const TextStyle(color: Colors.red)),
                  ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _loading ? null : _login,
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Entrar'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
