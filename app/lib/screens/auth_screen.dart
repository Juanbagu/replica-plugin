import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../boot.dart';

/// Acceso a GeoFleet con Supabase (email y contraseña). El primer usuario que se
/// registre queda como superadministrador.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _signUp = false;
  bool _loading = false;
  String? _err;
  String? _info;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final pass = _pass.text;
    if (email.isEmpty || pass.length < 8) {
      setState(() => _err = 'Pon un email y una contraseña de al menos 8 caracteres.');
      return;
    }
    setState(() {
      _loading = true;
      _err = null;
      _info = null;
    });
    try {
      final auth = Supabase.instance.client.auth;
      if (_signUp) {
        final res = await auth.signUp(email: email, password: pass);
        if (res.session == null) {
          setState(() {
            _loading = false;
            _signUp = false;
            _info = 'Cuenta creada. Si pide confirmación, revisa tu email y luego entra.';
          });
          return;
        }
      } else {
        await auth.signInWithPassword(email: email, password: pass);
      }
      if (!mounted) return;
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const TraccarGate()));
    } on AuthException catch (e) {
      if (mounted) setState(() {
        _loading = false;
        _err = e.message;
      });
    } catch (e) {
      if (mounted) setState(() {
        _loading = false;
        _err = 'No se pudo conectar: $e';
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
                const Icon(Icons.location_on, size: 56, color: Color(0xFF2BA84A)),
                const SizedBox(height: 8),
                const Text('GeoFleet',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(_signUp ? 'Crea tu cuenta' : 'Rastreo GPS · piloto',
                    style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 24),
                TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    decoration: const InputDecoration(
                        labelText: 'Email', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(
                    controller: _pass,
                    obscureText: true,
                    decoration: const InputDecoration(
                        labelText: 'Contraseña (mín. 8)',
                        border: OutlineInputBorder())),
                if (_err != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(_err!, style: const TextStyle(color: Colors.red)),
                  ),
                if (_info != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(_info!,
                        style: const TextStyle(color: Color(0xFF157A43))),
                  ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(_signUp ? 'Crear cuenta' : 'Entrar'),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => setState(() {
                            _signUp = !_signUp;
                            _err = null;
                            _info = null;
                          }),
                  child: Text(_signUp
                      ? '¿Ya tienes cuenta? Entra'
                      : '¿Primera vez? Crea tu cuenta'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
