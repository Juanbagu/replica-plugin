import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Gestión de usuarios (solo superadmin). Da de alta a un usuario con su email y
/// contraseña, y su rol. La creación la hace una función de servidor que
/// comprueba que quien llama es superadmin (la clave de servicio no está en la app).
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});
  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _name = TextEditingController();
  String _role = 'final';
  bool _loading = false;
  String? _msg;
  bool _ok = false;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final email = _email.text.trim();
    final pass = _pass.text;
    if (email.isEmpty || pass.length < 8) {
      setState(() {
        _ok = false;
        _msg = 'Pon un email y una contraseña de al menos 8 caracteres.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _msg = null;
    });
    try {
      final res = await Supabase.instance.client.functions.invoke(
        'admin-create-user',
        body: {
          'email': email,
          'password': pass,
          'role': _role,
          'full_name': _name.text.trim(),
        },
      );
      final data = res.data;
      if (res.status == 200) {
        setState(() {
          _ok = true;
          _msg = 'Usuario creado: $email. Dale ese email y contraseña para que entre.';
          _email.clear();
          _pass.clear();
          _name.clear();
        });
      } else {
        final err = (data is Map && data['error'] != null)
            ? data['error'].toString()
            : 'No se pudo crear (código ${res.status}).';
        setState(() {
          _ok = false;
          _msg = err;
        });
      }
    } catch (e) {
      setState(() {
        _ok = false;
        _msg = 'Error: $e';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Usuarios de la app')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Dar de alta un usuario',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          const Text(
              'Creas la cuenta y le pasas el email y la contraseña. Podrá entrar con un solo login.',
              style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 14),
          TextField(
              controller: _name,
              decoration: const InputDecoration(
                  labelText: 'Nombre', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: const InputDecoration(
                  labelText: 'Email', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(
              controller: _pass,
              decoration: const InputDecoration(
                  labelText: 'Contraseña (mín. 8)', border: OutlineInputBorder())),
          const SizedBox(height: 14),
          const Text('Tipo de usuario', style: TextStyle(fontWeight: FontWeight.bold)),
          RadioListTile<String>(
            dense: true,
            title: const Text('Usuario final'),
            subtitle: const Text('Solo ve lo que le asignes.'),
            value: 'final',
            groupValue: _role,
            onChanged: (v) => setState(() => _role = v!),
          ),
          RadioListTile<String>(
            dense: true,
            title: const Text('Gestor'),
            subtitle: const Text('Gestiona la flota de su empresa.'),
            value: 'gestor',
            groupValue: _role,
            onChanged: (v) => setState(() => _role = v!),
          ),
          if (_msg != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_msg!,
                  style: TextStyle(
                      color: _ok ? const Color(0xFF157A43) : Colors.red)),
            ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _loading ? null : _create,
            child: _loading
                ? const SizedBox(
                    height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Crear usuario'),
          ),
        ],
      ),
    );
  }
}
