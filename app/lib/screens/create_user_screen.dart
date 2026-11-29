import 'package:flutter/material.dart';
import '../traccar.dart';
import '../models.dart';

/// Alta real de subusuario: datos, rol, permisos marcables y equipos asignados.
class CreateUserScreen extends StatefulWidget {
  final Traccar api;
  final List<Device> devices;
  const CreateUserScreen({super.key, required this.api, required this.devices});
  @override
  State<CreateUserScreen> createState() => _CreateUserScreenState();
}

class _CreateUserScreenState extends State<CreateUserScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  String _role = 'final'; // 'final' | 'gestor'
  bool _editDevices = false;
  bool _history = true;
  bool _commands = false;
  final Set<int> _sel = {};
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_email.text.trim().isEmpty || _pass.text.length < 8) {
      setState(() => _err = 'Pon un email y una contraseña de al menos 8 caracteres.');
      return;
    }
    if (_sel.isEmpty) {
      setState(() => _err = 'Asigna al menos una baliza.');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final id = await widget.api.createUser(
        name: _name.text.trim(),
        email: _email.text.trim(),
        password: _pass.text,
        role: _role,
        gestorEditDevices: _editDevices,
        gestorHistory: _history,
        gestorCommands: _commands,
      );
      for (final did in _sel) {
        await widget.api.assignDevice(id, did);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _err = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo subusuario')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
                  labelText: 'Email (usuario)', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(
              controller: _pass,
              obscureText: true,
              decoration: const InputDecoration(
                  labelText: 'Contraseña (mín. 8)', border: OutlineInputBorder())),
          const SizedBox(height: 16),
          const Text('Tipo de usuario', style: TextStyle(fontWeight: FontWeight.bold)),
          RadioListTile<String>(
            dense: true,
            title: const Text('Usuario final'),
            subtitle: const Text('Solo ve las balizas asignadas. No toca nada.'),
            value: 'final',
            groupValue: _role,
            onChanged: (v) => setState(() => _role = v!),
          ),
          RadioListTile<String>(
            dense: true,
            title: const Text('Gestor'),
            subtitle: const Text('Ve varias balizas. Tú marcas qué puede hacer.'),
            value: 'gestor',
            groupValue: _role,
            onChanged: (v) => setState(() => _role = v!),
          ),
          if (_role == 'gestor') ...[
            CheckboxListTile(
              dense: true,
              title: const Text('Modificar equipos (ficha y tiempos)'),
              value: _editDevices,
              onChanged: (v) => setState(() => _editDevices = v ?? false),
            ),
            CheckboxListTile(
              dense: true,
              title: const Text('Ver recorrido / historial'),
              value: _history,
              onChanged: (v) => setState(() => _history = v ?? false),
            ),
            CheckboxListTile(
              dense: true,
              title: const Text('Enviar comandos (frecuencia, GPS, datos)'),
              value: _commands,
              onChanged: (v) => setState(() => _commands = v ?? false),
            ),
          ],
          const SizedBox(height: 12),
          const Text('Balizas asignadas', style: TextStyle(fontWeight: FontWeight.bold)),
          ...widget.devices.map((d) => CheckboxListTile(
                dense: true,
                title: Text(d.name.isEmpty ? d.uniqueId : d.name),
                value: _sel.contains(d.id),
                onChanged: (v) => setState(() {
                  if (v == true) {
                    _sel.add(d.id);
                  } else {
                    _sel.remove(d.id);
                  }
                }),
              )),
          if (_err != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_err!, style: const TextStyle(color: Colors.red)),
            ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: _busy
                ? const SizedBox(
                    height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Crear usuario'),
          ),
        ],
      ),
    );
  }
}
